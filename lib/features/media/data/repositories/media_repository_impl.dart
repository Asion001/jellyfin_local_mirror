import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';
import 'package:jellyfin_local_mirror/features/media/domain/repositories/media_repository.dart';

class MediaRepositoryImpl implements MediaRepository {
  MediaRepositoryImpl();

  final List<MediaItem> _remoteMedia = [
    const MediaItem(
      id: 'movie-1',
      name: 'Sample Movie',
      type: MediaType.movie,
      year: 2024,
      genres: ['Drama'],
      communityRating: 7.5,
    ),
    const MediaItem(
      id: 'series-1',
      name: 'Sample Series',
      type: MediaType.series,
      year: 2023,
      seasonCount: 2,
      episodeCount: 16,
    ),
    const MediaItem(
      id: 'season-1',
      name: 'Season 1',
      type: MediaType.season,
      parentId: 'series-1',
      seasonNumber: 1,
      episodeCount: 8,
      seriesId: 'series-1',
      seriesName: 'Sample Series',
    ),
    const MediaItem(
      id: 'episode-1',
      name: 'Episode 1',
      type: MediaType.episode,
      parentId: 'season-1',
      seasonNumber: 1,
      episodeNumber: 1,
      seriesId: 'series-1',
      seriesName: 'Sample Series',
    ),
  ];

  final List<MediaItem> _localMedia = [];

  List<MediaItem> _applyTypeFilter(
    List<MediaItem> items,
    List<String>? includeItemTypes,
  ) {
    if (includeItemTypes == null || includeItemTypes.isEmpty) {
      return items;
    }

    final allowedTypes = includeItemTypes
        .map((type) => type.toLowerCase().trim())
        .toSet();
    return items
        .where((item) => allowedTypes.contains(item.type.name))
        .toList();
  }

  List<MediaItem> _applyPagination(
    List<MediaItem> items, {
    int? limit,
    int? startIndex,
  }) {
    final start = startIndex ?? 0;
    if (start >= items.length) {
      return [];
    }

    final end = limit == null
        ? items.length
        : (start + limit).clamp(0, items.length);
    return items.sublist(start, end);
  }

  MediaItem? _findMediaItem(String itemId) {
    for (final item in _remoteMedia) {
      if (item.id == itemId) {
        return item;
      }
    }

    for (final item in _localMedia) {
      if (item.id == itemId) {
        return item;
      }
    }

    return null;
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getMediaItems({
    required String parentId,
    List<String>? includeItemTypes,
    int? limit,
    int? startIndex,
  }) async {
    final filteredByParent = _remoteMedia.where((item) {
      if (parentId.isEmpty) {
        return item.parentId == null;
      }
      return item.parentId == parentId || item.id == parentId;
    }).toList();

    final items = filteredByParent.isEmpty ? _remoteMedia : filteredByParent;
    final filtered = _applyTypeFilter(items, includeItemTypes);
    return Right(
      _applyPagination(filtered, limit: limit, startIndex: startIndex),
    );
  }

  @override
  Future<Either<Failure, MediaItem>> getMediaItem(String itemId) async {
    final match = _findMediaItem(itemId);
    if (match == null) {
      return const Left(ValidationFailure('Media item not found.'));
    }

    return Right(match);
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getSeasons(String seriesId) async {
    final seasons = _remoteMedia
        .where(
          (item) =>
              item.type == MediaType.season &&
              (item.seriesId == seriesId || item.parentId == seriesId),
        )
        .toList();
    return Right(seasons);
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getEpisodes({
    required String seriesId,
    required String seasonId,
  }) async {
    final episodes = _remoteMedia
        .where(
          (item) =>
              item.type == MediaType.episode &&
              item.seriesId == seriesId &&
              item.parentId == seasonId,
        )
        .toList();
    return Right(episodes);
  }

  @override
  Future<Either<Failure, List<MediaItem>>> searchMedia(String query) async {
    if (query.trim().isEmpty) {
      return const Right([]);
    }

    final lowerQuery = query.toLowerCase();
    final matches = _remoteMedia
        .where((item) => item.name.toLowerCase().contains(lowerQuery))
        .toList();
    return Right(matches);
  }

  @override
  Future<Either<Failure, List<MediaItem>>> getRecentlyAdded({
    int? limit,
  }) async {
    final items = _applyPagination(_remoteMedia, limit: limit, startIndex: 0);
    return Right(items);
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
