import 'package:dartz/dartz.dart';
import 'package:jellyfin_dart/jellyfin_dart.dart' show BaseItemKind;
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';

/// Repository interface for media operations
abstract class MediaRepository {
  /// Get all media items from the server
  Future<Either<Failure, List<MediaItem>>> getMediaItems({
    required String parentId,
    List<BaseItemKind>? includeItemTypes,
    int? limit,
    int? startIndex,
  });

  /// Get a specific media item by ID
  Future<Either<Failure, MediaItem>> getMediaItem(String itemId);

  /// Get seasons for a TV series
  Future<Either<Failure, List<MediaItem>>> getSeasons(String seriesId);

  /// Get episodes for a season
  Future<Either<Failure, List<MediaItem>>> getEpisodes({
    required String seriesId,
    required String seasonId,
  });

  /// Search for media items
  Future<Either<Failure, List<MediaItem>>> searchMedia(String query);

  /// Get recently added media
  Future<Either<Failure, List<MediaItem>>> getRecentlyAdded({int? limit});

  /// Get media from local storage
  Future<Either<Failure, List<MediaItem>>> getLocalMedia();

  /// Save media info to local storage
  Future<Either<Failure, void>> saveMediaInfo(MediaItem mediaItem);

  /// Delete local media
  Future<Either<Failure, void>> deleteLocalMedia(String mediaId);
}
