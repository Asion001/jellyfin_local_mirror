import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/entities/sync_task.dart';

/// Repository interface for sync operations
abstract class SyncRepository {
  /// Create a new sync task
  Future<Either<Failure, SyncTask>> createSyncTask({
    required String mediaId,
    required String mediaName,
    required String mediaType,
  });

  /// Start a sync task
  Future<Either<Failure, void>> startSyncTask(String taskId);

  /// Pause a sync task
  Future<Either<Failure, void>> pauseSyncTask(String taskId);

  /// Resume a paused sync task
  Future<Either<Failure, void>> resumeSyncTask(String taskId);

  /// Cancel a sync task
  Future<Either<Failure, void>> cancelSyncTask(String taskId);

  /// Get all sync tasks
  Future<Either<Failure, List<SyncTask>>> getAllSyncTasks();

  /// Get active sync tasks
  Future<Either<Failure, List<SyncTask>>> getActiveSyncTasks();

  /// Get sync task by ID
  Future<Either<Failure, SyncTask>> getSyncTask(String taskId);

  /// Stream sync task progress
  Stream<Either<Failure, SyncTask>> watchSyncTask(String taskId);

  /// Delete a sync task
  Future<Either<Failure, void>> deleteSyncTask(String taskId);

  /// Download media file
  Future<Either<Failure, String>> downloadMedia({
    required String mediaId,
    required String taskId,
    required void Function(int received, int total) onProgress,
    MediaItem? mediaItem,
    void Function(String localPath)? onStart,
  });
}
