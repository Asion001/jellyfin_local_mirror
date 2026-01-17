import 'package:dartz/dartz.dart';
import 'package:jellyfin_dart/jellyfin_dart.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/media/data/datasources/media_remote_data_source.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';
import 'package:jellyfin_local_mirror/features/media/domain/repositories/media_repository.dart';

class MediaRepositoryImpl implements MediaRepository {
  MediaRepositoryImpl({
    required MediaRemoteDataSource remoteDataSource,
    required AuthLocalDataSource authLocalDataSource,
  }) : _remoteDataSource = remoteDataSource,
       _authLocalDataSource = authLocalDataSource;

  final MediaRemoteDataSource _remoteDataSource;
  final AuthLocalDataSource _authLocalDataSource;

  final List<MediaItem> _localMedia = [];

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
      return Right(items);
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
      return Right(episodes);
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
      return Right(results);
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
      return Right(items);
    } catch (error) {
      return Left(ServerFailure('Failed to load recent media: $error'));
    }
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getLocalMedia() async {
    return Right(List.unmodifiable(_localMedia));
  }

  @override
  Future<Either<Failure, void>> saveMediaInfo(MediaItem mediaItem) async {
    final index = _localMedia.indexWhere((item) => item.id == mediaItem.id);
    final updatedItem = mediaItem.copyWith(isSynced: true);
    if (index == -1) {
      _localMedia.add(updatedItem);
    } else {
      _localMedia[index] = updatedItem;
    }
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> deleteLocalMedia(String mediaId) async {
    _localMedia.removeWhere((item) => item.id == mediaId);
    return const Right(null);
  }
}
