import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:jellyfin_dart/jellyfin_dart.dart' as jf;
import 'package:jellyfin_local_mirror/core/network/network_client.dart';
import 'package:jellyfin_local_mirror/core/utils/map_utils.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';

abstract class MediaRemoteDataSource {
  Future<List<MediaItem>> getItems({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String parentId,
    List<jf.BaseItemKind>? includeItemTypes,
    int? limit,
    int? startIndex,
  });

  Future<MediaItem> getItem({
    required String serverUrl,
    required String accessToken,
    required String itemId,
  });

  Future<List<MediaItem>> getSeasons({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String seriesId,
  });

  Future<List<MediaItem>> getEpisodes({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String seriesId,
    required String seasonId,
  });

  Future<List<MediaItem>> searchMedia({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String query,
    int? limit,
  });

  Future<List<MediaItem>> getRecentlyAdded({
    required String serverUrl,
    required String userId,
    required String accessToken,
    int? limit,
  });
}

class JellyfinMediaRemoteDataSource implements MediaRemoteDataSource {
  JellyfinMediaRemoteDataSource({
    required NetworkClient networkClient,
    String? deviceId,
    this.clientName = 'Jellyfin Local Mirror',
    this.deviceName = 'Flutter',
    this.appVersion = '0.1.0',
  }) : _networkClient = networkClient,
       _deviceId = deviceId ?? _generateId();

  final String clientName;
  final String deviceName;
  final String appVersion;
  final NetworkClient _networkClient;
  final String _deviceId;
  static final Random _random = Random.secure();

  static String _generateId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64Url.encode(bytes);
  }

  Dio _createDio(String serverUrl, String accessToken) {
    final dio = _networkClient.createWithBaseUrl(_normalizeBaseUrl(serverUrl));
    dio.options.headers['X-Emby-Authorization'] = _buildAuthHeader();
    dio.options.headers['X-Emby-Token'] = accessToken;
    return dio;
  }

  String _buildAuthHeader() {
    return 'MediaBrowser Client="$clientName", '
        'Device="$deviceName", '
        'DeviceId="$_deviceId", '
        'Version="$appVersion"';
  }

  String _normalizeBaseUrl(String serverUrl) {
    final trimmed = serverUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  @override
  Future<List<MediaItem>> getItems({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String parentId,
    List<jf.BaseItemKind>? includeItemTypes,
    int? limit,
    int? startIndex,
  }) async {
    final hasParent = parentId.trim().isNotEmpty;
    final shouldRecursive = !hasParent;
    final dio = _createDio(serverUrl, accessToken);
    final response = await dio.get<dynamic>(
      '/Users/$userId/Items',
      queryParameters: {
        'ParentId': hasParent ? parentId : null,
        'IncludeItemTypes': _formatItemTypes(includeItemTypes),
        'ExcludeItemTypes': _excludeItemTypes(includeItemTypes),
        'IsFolder': _isFolderFilter(includeItemTypes),
        'MediaTypes': _mediaTypesFilter(includeItemTypes),
        'StartIndex': startIndex,
        'Limit': limit,
        'Recursive': shouldRecursive,
      }..removeWhere((_, value) => value == null),
    );
    var items = _mapItems(response.data);
    if (_isMovieQuery(includeItemTypes)) {
      items = _filterMovieItems(items);
      if (items.isEmpty) {
        items = await _fetchMovieItemsFromViews(
          dio,
          userId,
          limit: limit,
          startIndex: startIndex,
        );
        items = _filterMovieItems(items);
      }
    }
    return items.map(_mapMediaItem).toList();
  }

  @override
  Future<MediaItem> getItem({
    required String serverUrl,
    required String accessToken,
    required String itemId,
  }) async {
    final dio = _createDio(serverUrl, accessToken);
    final response = await dio.get<dynamic>('/Items/$itemId');
    final data = asStringKeyedMap(response.data);
    if (data.isEmpty) {
      throw StateError('Media item not found.');
    }
    return _mapMediaItem(data);
  }

  @override
  Future<List<MediaItem>> getSeasons({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String seriesId,
  }) async {
    final dio = _createDio(serverUrl, accessToken);
    final response = await dio.get<dynamic>(
      '/Users/$userId/Items',
      queryParameters: {
        'ParentId': seriesId,
        'IncludeItemTypes': _formatItemTypes(
          const [jf.BaseItemKind.season],
        ),
        'Recursive': false,
      },
    );
    final items = _mapItems(response.data);
    return items.map(_mapMediaItem).toList();
  }

  @override
  Future<List<MediaItem>> getEpisodes({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String seriesId,
    required String seasonId,
  }) async {
    final dio = _createDio(serverUrl, accessToken);
    final response = await dio.get<dynamic>(
      '/Users/$userId/Items',
      queryParameters: {
        'ParentId': seasonId,
        'IncludeItemTypes': _formatItemTypes(
          const [jf.BaseItemKind.episode],
        ),
        'Recursive': false,
      },
    );
    final items = _mapItems(response.data);
    return items.map(_mapMediaItem).toList();
  }

  @override
  Future<List<MediaItem>> searchMedia({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String query,
    int? limit,
  }) async {
    final dio = _createDio(serverUrl, accessToken);
    final response = await dio.get<dynamic>(
      '/Users/$userId/Items',
      queryParameters: {
        'SearchTerm': query,
        'Recursive': true,
        'Limit': limit,
      }..removeWhere((_, value) => value == null),
    );
    final items = _mapItems(response.data);
    return items.map(_mapMediaItem).toList();
  }

  @override
  Future<List<MediaItem>> getRecentlyAdded({
    required String serverUrl,
    required String userId,
    required String accessToken,
    int? limit,
  }) async {
    final dio = _createDio(serverUrl, accessToken);
    final response = await dio.get<dynamic>(
      '/Users/$userId/Items',
      queryParameters: {
        'SortBy': 'DateCreated',
        'SortOrder': 'Descending',
        'Limit': limit,
        'Recursive': true,
      }..removeWhere((_, value) => value == null),
    );
    final items = _mapItems(response.data);
    return items.map(_mapMediaItem).toList();
  }

  List<Map<String, dynamic>> _mapItems(Object? data) {
    if (data is Map) {
      final map = asStringKeyedMap(data);
      final rawItems = map['Items'] ?? map['items'];
      return _mapItemList(rawItems);
    }
    return _mapItemList(data);
  }

  List<Map<String, dynamic>> _mapItemList(Object? raw) {
    if (raw is List) {
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return [];
  }

  String? _formatItemTypes(List<jf.BaseItemKind>? types) {
    if (types == null || types.isEmpty) {
      return null;
    }
    return types.map(_mapItemKind).join(',');
  }

  String? _excludeItemTypes(List<jf.BaseItemKind>? includeItemTypes) {
    if (includeItemTypes == null || includeItemTypes.isEmpty) {
      return null;
    }
    if (includeItemTypes.contains(jf.BaseItemKind.movie)) {
      return 'BoxSet';
    }
    return null;
  }

  bool _isMovieQuery(List<jf.BaseItemKind>? includeItemTypes) {
    if (includeItemTypes == null || includeItemTypes.isEmpty) {
      return false;
    }
    return includeItemTypes.contains(jf.BaseItemKind.movie);
  }

  List<Map<String, dynamic>> _filterMovieItems(
    List<Map<String, dynamic>> items,
  ) {
    return items.where((item) {
      final type = readString(item, ['Type', 'type'])?.toLowerCase().trim();
      if (type == 'boxset') {
        return false;
      }
      final isFolder = item['IsFolder'];
      if (isFolder is bool && isFolder) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<List<Map<String, dynamic>>> _fetchMovieItemsFromViews(
    Dio dio,
    String userId, {
    int? limit,
    int? startIndex,
  }) async {
    final viewsResponse = await dio.get<dynamic>(
      '/Users/$userId/Views',
    );
    final views = _mapItems(viewsResponse.data);
    final movieView = views.firstWhere(
      (view) {
        final collectionType = readString(view, [
          'CollectionType',
          'collectionType',
        ])?.toLowerCase().trim();
        return collectionType == 'movies' || collectionType == 'movie';
      },
      orElse: () => <String, dynamic>{},
    );
    final viewId = readString(movieView, ['Id', 'id']);
    if (viewId == null || viewId.isEmpty) {
      return [];
    }
    final itemsResponse = await dio.get<dynamic>(
      '/Users/$userId/Items',
      queryParameters: {
        'ParentId': viewId,
        'IncludeItemTypes': 'Movie',
        'ExcludeItemTypes': 'BoxSet',
        'IsFolder': false,
        'MediaTypes': 'Video',
        'StartIndex': startIndex,
        'Limit': limit,
        'Recursive': true,
      }..removeWhere((_, value) => value == null),
    );
    return _mapItems(itemsResponse.data);
  }

  bool? _isFolderFilter(List<jf.BaseItemKind>? includeItemTypes) {
    if (includeItemTypes == null || includeItemTypes.isEmpty) {
      return null;
    }
    if (includeItemTypes.contains(jf.BaseItemKind.movie)) {
      return false;
    }
    return null;
  }

  String? _mediaTypesFilter(List<jf.BaseItemKind>? includeItemTypes) {
    if (includeItemTypes == null || includeItemTypes.isEmpty) {
      return null;
    }
    if (includeItemTypes.contains(jf.BaseItemKind.movie)) {
      return 'Video';
    }
    return null;
  }

  String _mapItemKind(jf.BaseItemKind kind) {
    switch (kind) {
      case jf.BaseItemKind.movie:
        return 'Movie';
      case jf.BaseItemKind.series:
        return 'Series';
      case jf.BaseItemKind.season:
        return 'Season';
      case jf.BaseItemKind.episode:
        return 'Episode';
      case jf.BaseItemKind.folder:
        return 'Folder';
      case jf.BaseItemKind.userView:
        return 'UserView';
      case jf.BaseItemKind.userRootFolder:
        return 'UserRootFolder';
      case jf.BaseItemKind.aggregateFolder:
        return 'AggregateFolder';
      case jf.BaseItemKind.collectionFolder:
        return 'CollectionFolder';
      case jf.BaseItemKind.playlistsFolder:
        return 'PlaylistsFolder';
      case jf.BaseItemKind.basePluginFolder:
        return 'BasePluginFolder';
      case jf.BaseItemKind.manualPlaylistsFolder:
        return 'ManualPlaylistsFolder';
      case _:
        return kind.name;
    }
  }

  MediaItem _mapMediaItem(Map<String, dynamic> item) {
    final id = readString(item, ['Id', 'id']);
    if (id == null || id.isEmpty) {
      throw StateError('Media item is missing an id.');
    }
    final type = _mapType(readString(item, ['Type', 'type']));
    final isEpisode = type == MediaType.episode;
    final isSeason = type == MediaType.season;
    return MediaItem(
      id: id,
      name: readString(item, ['Name', 'name']) ?? 'Unknown',
      type: type,
      overview: readString(item, ['Overview', 'overview']),
      parentId: readString(item, ['ParentId', 'parentId']),
      year: _readInt(item, ['ProductionYear', 'productionYear']),
      premiereDate: readString(item, ['PremiereDate', 'premiereDate']),
      communityRating: _readDouble(item, ['CommunityRating']),
      officialRating: readString(item, ['OfficialRating', 'officialRating']),
      runTimeTicks: _readInt(item, ['RunTimeTicks', 'runTimeTicks']),
      genres: _readStringList(item, ['Genres', 'genres']),
      imageTag: _primaryImageTag(item),
      backdropImageTag: _backdropImageTag(item),
      seasonNumber: isEpisode
          ? _readInt(item, ['ParentIndexNumber', 'parentIndexNumber'])
          : (isSeason ? _readInt(item, ['IndexNumber', 'indexNumber']) : null),
      episodeNumber: isEpisode
          ? _readInt(item, ['IndexNumber', 'indexNumber'])
          : null,
      seriesId: readString(item, ['SeriesId', 'seriesId']),
      seriesName: readString(item, ['SeriesName', 'seriesName']),
      seasonCount: type == MediaType.series
          ? _readInt(item, ['ChildCount', 'childCount'])
          : null,
      episodeCount: _readInt(item, ['EpisodeCount', 'episodeCount']),
    );
  }

  MediaType _mapType(String? rawType) {
    final type = rawType?.toLowerCase().trim();
    switch (type) {
      case 'movie':
        return MediaType.movie;
      case 'series':
        return MediaType.series;
      case 'season':
        return MediaType.season;
      case 'episode':
        return MediaType.episode;
      case 'boxset':
      case 'folder':
      case 'userview':
      case 'userrootfolder':
      case 'aggregatefolder':
      case 'collectionfolder':
      case 'playlistsfolder':
      case 'basepluginfolder':
      case 'manualplaylistsfolder':
        return MediaType.folder;
      default:
        return MediaType.folder;
    }
  }

  String? _primaryImageTag(Map<String, dynamic> item) {
    final tags = item['ImageTags'] ?? item['imageTags'];
    if (tags == null) {
      return null;
    }
    if (tags is Map) {
      if (tags.isEmpty) {
        return null;
      }
      final map = asStringKeyedMap(tags);
      return readString(map, ['Primary', 'primary']) ??
          (map.values.isNotEmpty ? map.values.first.toString() : null);
    }
    return null;
  }

  String? _backdropImageTag(Map<String, dynamic> item) {
    final tags = item['BackdropImageTags'] ?? item['backdropImageTags'];
    if (tags == null) {
      return null;
    }
    if (tags is List) {
      if (tags.isEmpty) {
        return null;
      }
      return tags.first.toString();
    }
    return null;
  }

  int? _readInt(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is int) {
        return value;
      }
      if (value is num) {
        return value.toInt();
      }
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }

  double? _readDouble(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is double) {
        return value;
      }
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }

  List<String> _readStringList(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is List) {
        return value.map((item) => item.toString()).toList();
      }
    }
    return const [];
  }
}
