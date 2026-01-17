import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:jellyfin_dart/jellyfin_dart.dart' show BaseItemKind;
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/core/settings/app_settings.dart';
import 'package:jellyfin_local_mirror/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/media/data/datasources/media_local_data_source.dart';
import 'package:jellyfin_local_mirror/features/media/data/datasources/media_remote_data_source.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';
import 'package:jellyfin_local_mirror/features/media/domain/repositories/media_repository.dart';
import 'package:path/path.dart' as p;

class MediaRepositoryImpl implements MediaRepository {
  MediaRepositoryImpl({
    required MediaRemoteDataSource remoteDataSource,
    required AuthLocalDataSource authLocalDataSource,
    required MediaLocalDataSource localDataSource,
    required AppSettings settings,
  }) : _remoteDataSource = remoteDataSource,
       _authLocalDataSource = authLocalDataSource,
       _localDataSource = localDataSource,
       _settings = settings;

  final MediaRemoteDataSource _remoteDataSource;
  final AuthLocalDataSource _authLocalDataSource;
  final MediaLocalDataSource _localDataSource;
  final AppSettings _settings;

  Failure? _validateConnection(ServerConnection? connection) {
    if (connection == null) {
      return const AuthenticationFailure('No active server connection.');
    }
    if (connection.url.trim().isEmpty) {
      return const ValidationFailure('Server URL is missing.');
    }
    if (connection.userId == null || connection.userId!.isEmpty) {
      return const AuthenticationFailure('User ID is missing.');
    }
    if (connection.accessToken == null || connection.accessToken!.isEmpty) {
      return const AuthenticationFailure('Access token is missing.');
    }
    return null;
  }

  List<MediaItem> _mergeLocalInfo(
    List<MediaItem> remoteItems,
    List<MediaItem> localItems,
  ) {
    if (remoteItems.isEmpty || localItems.isEmpty) {
      return remoteItems;
    }
    final localById = {
      for (final item in localItems)
        if (item.id.isNotEmpty) item.id: item,
    };
    final localByKey = <String, MediaItem>{
      for (final item in localItems)
        if (_buildSyncKey(item) != null) _buildSyncKey(item)!: item,
    };
    return remoteItems
        .map((item) {
          final local = localById[item.id] ?? localByKey[_buildSyncKey(item)];
          if (local == null) {
            return item;
          }
          return item.copyWith(
            isSynced: true,
            localPath: local.localPath,
          );
        })
        .toList(growable: false);
  }

  String _normalizeKeyPart(String? value) {
    return (value ?? '').trim().toLowerCase();
  }

  String? _buildSyncKey(MediaItem item) {
    final name = _normalizeKeyPart(item.name);
    if (name.isEmpty) {
      return null;
    }
    switch (item.type) {
      case MediaType.movie:
        return 'movie|$name';
      case MediaType.episode:
        final series = _normalizeKeyPart(item.seriesName);
        final season = item.seasonNumber?.toString() ?? '';
        final episode = item.episodeNumber?.toString() ?? '';
        if (series.isEmpty && season.isEmpty && episode.isEmpty) {
          return 'episode|$name';
        }
        return 'episode|$series|$season|$episode|$name';
      case _:
        return null;
    }
  }

  MediaType _inferMediaType(String? libraryType, String? seasonSegment) {
    final normalized = libraryType?.toLowerCase().trim();
    if (normalized == 'movies') {
      return MediaType.movie;
    }
    if (normalized == 'shows' || normalized == 'series' || normalized == 'tv') {
      if (seasonSegment != null && seasonSegment.trim().isNotEmpty) {
        return MediaType.episode;
      }
      return MediaType.series;
    }
    return MediaType.folder;
  }

  int? _parseSeasonNumber(String? segment) {
    if (segment == null) {
      return null;
    }
    final match = RegExp(
      r'season\s*(\d+)',
      caseSensitive: false,
    ).firstMatch(segment);
    if (match == null) {
      return null;
    }
    return int.tryParse(match.group(1) ?? '');
  }

  Future<List<MediaItem>> _scanLocalMedia(String root) async {
    final directory = Directory(root);
    if (!directory.existsSync()) {
      return const [];
    }

    final items = <MediaItem>[];
    await for (final entity in directory.list(recursive: true)) {
      if (entity is! File) {
        continue;
      }
      final relativePath = p.relative(entity.path, from: root);
      final segments = p.split(relativePath);
      if (segments.isEmpty) {
        continue;
      }
      final librarySegment = segments.isNotEmpty ? segments.first : '';
      final seriesSegment = segments.length > 1 ? segments[1] : null;
      final seasonSegment = segments.length > 2 ? segments[2] : null;
      final title = p.basenameWithoutExtension(entity.path);
      items.add(
        MediaItem(
          id: entity.path,
          name: title.isEmpty ? entity.path : title,
          type: _inferMediaType(librarySegment, seasonSegment),
          isSynced: true,
          localPath: entity.path,
          seriesName: seriesSegment,
          seasonNumber: _parseSeasonNumber(seasonSegment),
        ),
      );
    }

    return items;
  }

  Future<List<MediaItem>> _getLocalMediaSnapshot() async {
    final downloadRoot = await _settings.getEffectiveDownloadRoot();
    final scanned = await _scanLocalMedia(downloadRoot);
    final stored = await _localDataSource.getLocalMedia();
    if (stored.isEmpty) {
      return scanned;
    }
    final combined = <MediaItem>[];
    final seen = <String>{};
    for (final item in stored) {
      combined.add(item);
      final key = item.localPath ?? item.id;
      if (key.isNotEmpty) {
        seen.add(key);
      }
    }
    for (final item in scanned) {
      final key = item.localPath ?? item.id;
      if (!seen.contains(key)) {
        combined.add(item);
      }
    }
    return combined;
  }

  Future<ServerConnection?> _getConnection() async {
    return _authLocalDataSource.getCurrentConnection();
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getMediaItems({
    required String parentId,
    List<BaseItemKind>? includeItemTypes,
    int? limit,
    int? startIndex,
  }) async {
    try {
      final connection = await _getConnection();
      final failure = _validateConnection(connection);
      if (failure != null) {
        return Left(failure);
      }
      final items = await _remoteDataSource.getItems(
        serverUrl: connection!.url,
        userId: connection.userId!,
        accessToken: connection.accessToken!,
        parentId: parentId,
        includeItemTypes: includeItemTypes,
        limit: limit,
        startIndex: startIndex,
      );
      final localItems = await _getLocalMediaSnapshot();
      return Right(_mergeLocalInfo(items, localItems));
    } catch (error) {
      return Left(ServerFailure('Failed to load media items: $error'));
    }
  }

  @override
  Future<Either<Failure, MediaItem>> getMediaItem(String itemId) async {
    try {
      final connection = await _getConnection();
      final failure = _validateConnection(connection);
      if (failure != null) {
        return Left(failure);
      }
      final item = await _remoteDataSource.getItem(
        serverUrl: connection!.url,
        accessToken: connection.accessToken!,
        itemId: itemId,
      );
      return Right(item);
    } catch (error) {
      return Left(ServerFailure('Failed to load media item: $error'));
    }
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getSeasons(String seriesId) async {
    try {
      final connection = await _getConnection();
      final failure = _validateConnection(connection);
      if (failure != null) {
        return Left(failure);
      }
      final seasons = await _remoteDataSource.getSeasons(
        serverUrl: connection!.url,
        userId: connection.userId!,
        accessToken: connection.accessToken!,
        seriesId: seriesId,
      );
      return Right(seasons);
    } catch (error) {
      return Left(ServerFailure('Failed to load seasons: $error'));
    }
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getEpisodes({
    required String seriesId,
    required String seasonId,
  }) async {
    try {
      final connection = await _getConnection();
      final failure = _validateConnection(connection);
      if (failure != null) {
        return Left(failure);
      }
      final episodes = await _remoteDataSource.getEpisodes(
        serverUrl: connection!.url,
        userId: connection.userId!,
        accessToken: connection.accessToken!,
        seriesId: seriesId,
        seasonId: seasonId,
      );
      final localItems = await _getLocalMediaSnapshot();
      return Right(_mergeLocalInfo(episodes, localItems));
    } catch (error) {
      return Left(ServerFailure('Failed to load episodes: $error'));
    }
  }

  @override
  Future<Either<Failure, List<MediaItem>>> searchMedia(String query) async {
    if (query.trim().isEmpty) {
      return const Right([]);
    }

    try {
      final connection = await _getConnection();
      final failure = _validateConnection(connection);
      if (failure != null) {
        return Left(failure);
      }
      final results = await _remoteDataSource.searchMedia(
        serverUrl: connection!.url,
        userId: connection.userId!,
        accessToken: connection.accessToken!,
        query: query,
      );
      final localItems = await _getLocalMediaSnapshot();
      return Right(_mergeLocalInfo(results, localItems));
    } catch (error) {
      return Left(ServerFailure('Failed to search media: $error'));
    }
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getRecentlyAdded({
    int? limit,
  }) async {
    try {
      final connection = await _getConnection();
      final failure = _validateConnection(connection);
      if (failure != null) {
        return Left(failure);
      }
      final items = await _remoteDataSource.getRecentlyAdded(
        serverUrl: connection!.url,
        userId: connection.userId!,
        accessToken: connection.accessToken!,
        limit: limit,
      );
      final localItems = await _getLocalMediaSnapshot();
      return Right(_mergeLocalInfo(items, localItems));
    } catch (error) {
      return Left(ServerFailure('Failed to load recent media: $error'));
    }
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getLocalMedia() async {
    try {
      final combined = await _getLocalMediaSnapshot();
      return Right(List.unmodifiable(combined));
    } catch (error) {
      return Left(CacheFailure('Failed to load local media: $error'));
    }
  }

  @override
  Future<Either<Failure, void>> saveMediaInfo(MediaItem mediaItem) async {
    try {
      await _localDataSource.saveMedia(mediaItem);
      return const Right(null);
    } catch (error) {
      return Left(CacheFailure('Failed to save local media: $error'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteLocalMedia(String mediaId) async {
    try {
      await _localDataSource.deleteMedia(mediaId);
      return const Right(null);
    } catch (error) {
      return Left(CacheFailure('Failed to delete local media: $error'));
    }
  }
}
