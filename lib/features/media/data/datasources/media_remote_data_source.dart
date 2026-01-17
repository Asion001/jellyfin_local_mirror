import 'dart:convert';
import 'dart:math';

import 'package:jellyfin_dart/jellyfin_dart.dart' as jf;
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
    String? deviceId,
    this.clientName = 'Jellyfin Local Mirror',
    this.deviceName = 'Flutter',
    this.appVersion = '0.1.0',
  }) : _deviceId = deviceId ?? _generateId();

  final String clientName;
  final String deviceName;
  final String appVersion;
  final String _deviceId;
  static final Random _random = Random.secure();

  static String _generateId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64Url.encode(bytes);
  }

  jf.JellyfinDart _createClient(String serverUrl, String accessToken) {
    final client = jf.JellyfinDart(basePathOverride: serverUrl)
      ..setMediaBrowserAuth(
        deviceId: _deviceId,
        version: appVersion,
        client: clientName,
        device: deviceName,
        token: accessToken,
      );
    return client;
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
    final client = _createClient(serverUrl, accessToken);
    final hasParent = parentId.trim().isNotEmpty;
    final shouldRecursive = !hasParent;
    final response = await client.getItemsApi().getItems(
      userId: userId,
      parentId: hasParent ? parentId : null,
      includeItemTypes: includeItemTypes,
      startIndex: startIndex,
      limit: limit,
      recursive: shouldRecursive,
    );
    final items = response.data?.items ?? const <jf.BaseItemDto>[];
    return items.map(_mapMediaItem).toList();
  }

  @override
  Future<MediaItem> getItem({
    required String serverUrl,
    required String accessToken,
    required String itemId,
  }) async {
    final client = _createClient(serverUrl, accessToken);
    final response = await client.getItemsApi().getItems(
      ids: [itemId],
      limit: 1,
    );
    final items = response.data?.items ?? const <jf.BaseItemDto>[];
    if (items.isEmpty) {
      throw StateError('Media item not found.');
    }
    return _mapMediaItem(items.first);
  }

  @override
  Future<List<MediaItem>> getSeasons({
    required String serverUrl,
    required String userId,
    required String accessToken,
    required String seriesId,
  }) async {
    final client = _createClient(serverUrl, accessToken);
    final response = await client.getItemsApi().getItems(
      userId: userId,
      parentId: seriesId,
      includeItemTypes: const [jf.BaseItemKind.season],
      recursive: false,
    );
    final items = response.data?.items ?? const <jf.BaseItemDto>[];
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
    final client = _createClient(serverUrl, accessToken);
    final response = await client.getItemsApi().getItems(
      userId: userId,
      parentId: seasonId,
      includeItemTypes: const [jf.BaseItemKind.episode],
      recursive: false,
    );
    final items = response.data?.items ?? const <jf.BaseItemDto>[];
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
    final client = _createClient(serverUrl, accessToken);
    final response = await client.getItemsApi().getItems(
      userId: userId,
      searchTerm: query,
      recursive: true,
      limit: limit,
    );
    final items = response.data?.items ?? const <jf.BaseItemDto>[];
    return items.map(_mapMediaItem).toList();
  }

  @override
  Future<List<MediaItem>> getRecentlyAdded({
    required String serverUrl,
    required String userId,
    required String accessToken,
    int? limit,
  }) async {
    final client = _createClient(serverUrl, accessToken);
    final response = await client.getItemsApi().getItems(
      userId: userId,
      sortBy: const [jf.ItemSortBy.dateCreated],
      sortOrder: const [jf.SortOrder.descending],
      limit: limit,
      recursive: true,
    );
    final items = response.data?.items ?? const <jf.BaseItemDto>[];
    return items.map(_mapMediaItem).toList();
  }

  MediaItem _mapMediaItem(jf.BaseItemDto item) {
    final id = item.id;
    if (id == null || id.isEmpty) {
      throw StateError('Media item is missing an id.');
    }
    final type = _mapType(item.type);
    final isEpisode = type == MediaType.episode;
    final isSeason = type == MediaType.season;
    return MediaItem(
      id: id,
      name: item.name ?? 'Unknown',
      type: type,
      overview: item.overview,
      parentId: item.parentId,
      year: item.productionYear,
      premiereDate: item.premiereDate?.toIso8601String(),
      communityRating: item.communityRating,
      officialRating: item.officialRating,
      runTimeTicks: item.runTimeTicks,
      genres: item.genres ?? const [],
      imageTag: _primaryImageTag(item),
      backdropImageTag: _backdropImageTag(item),
      seasonNumber: isEpisode
          ? item.parentIndexNumber
          : (isSeason ? item.indexNumber : null),
      episodeNumber: isEpisode ? item.indexNumber : null,
      seriesId: item.seriesId,
      seriesName: item.seriesName,
      seasonCount: type == MediaType.series ? item.childCount : null,
      episodeCount: item.episodeCount,
    );
  }

  MediaType _mapType(jf.BaseItemKind? type) {
    switch (type) {
      case jf.BaseItemKind.movie:
        return MediaType.movie;
      case jf.BaseItemKind.series:
        return MediaType.series;
      case jf.BaseItemKind.season:
        return MediaType.season;
      case jf.BaseItemKind.episode:
        return MediaType.episode;
      case jf.BaseItemKind.folder:
      case jf.BaseItemKind.userView:
      case jf.BaseItemKind.userRootFolder:
      case jf.BaseItemKind.aggregateFolder:
      case jf.BaseItemKind.collectionFolder:
      case jf.BaseItemKind.playlistsFolder:
      case jf.BaseItemKind.basePluginFolder:
      case jf.BaseItemKind.manualPlaylistsFolder:
        return MediaType.folder;
      default:
        return MediaType.folder;
    }
  }

  String? _primaryImageTag(jf.BaseItemDto item) {
    final tags = item.imageTags;
    if (tags == null || tags.isEmpty) {
      return null;
    }
    return tags['Primary'] ?? tags['primary'] ?? tags.values.first;
  }

  String? _backdropImageTag(jf.BaseItemDto item) {
    final tags = item.backdropImageTags;
    if (tags == null || tags.isEmpty) {
      return null;
    }
    return tags.first;
  }
}
