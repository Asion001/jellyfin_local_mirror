import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/entities/sync_task.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/repositories/sync_repository.dart';

class SyncRepositoryImpl implements SyncRepository {
  static final Random _random = Random.secure();
  final List<SyncTask> _tasks = [];
  final _taskUpdates = StreamController<Either<Failure, SyncTask>>.broadcast();

  String _generateId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64Url.encode(bytes);
  }

  int _taskIndex(String taskId) {
    return _tasks.indexWhere((task) => task.id == taskId);
  }

  Either<Failure, SyncTask> _updateTask(
    String taskId, {
    SyncStatus? status,
    double? progress,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    final index = _taskIndex(taskId);
    if (index == -1) {
      return const Left(ValidationFailure('Sync task not found.'));
    }

    final current = _tasks[index];
    final updated = current.copyWith(
      status: status ?? current.status,
      progress: progress ?? current.progress,
      startedAt: startedAt ?? current.startedAt,
      completedAt: completedAt ?? current.completedAt,
    );
    _tasks[index] = updated;
    _taskUpdates.add(Right(updated));
    return Right(updated);
  }

  @override
  Future<Either<Failure, SyncTask>> createSyncTask({
    required String mediaId,
    required String mediaName,
    required String mediaType,
  }) async {
    final task = SyncTask(
      id: _generateId(),
      mediaId: mediaId,
      mediaName: mediaName,
      mediaType: mediaType,
      status: SyncStatus.pending,
      progress: 0.0,
      createdAt: DateTime.now(),
    );
    _tasks.add(task);
    _taskUpdates.add(Right(task));
    return Right(task);
  }

  @override
  Future<Either<Failure, void>> startSyncTask(String taskId) async {
    final result = _updateTask(
      taskId,
      status: SyncStatus.downloading,
      startedAt: DateTime.now(),
    );
    return result.fold(Left.new, (_) => const Right(null));
  }

  @override
  Future<Either<Failure, void>> pauseSyncTask(String taskId) async {
    final result = _updateTask(taskId, status: SyncStatus.paused);
    return result.fold(Left.new, (_) => const Right(null));
  }

  @override
  Future<Either<Failure, void>> resumeSyncTask(String taskId) async {
    final result = _updateTask(taskId, status: SyncStatus.downloading);
    return result.fold(Left.new, (_) => const Right(null));
  }

  @override
  Future<Either<Failure, void>> cancelSyncTask(String taskId) async {
    final result = _updateTask(taskId, status: SyncStatus.cancelled);
    return result.fold(Left.new, (_) => const Right(null));
  }

  @override
  Future<Either<Failure, List<SyncTask>>> getAllSyncTasks() async {
    return Right(List.unmodifiable(_tasks));
  }

  @override
  Future<Either<Failure, List<SyncTask>>> getActiveSyncTasks() async {
    final activeTasks = _tasks
        .where(
          (task) =>
              task.status == SyncStatus.pending ||
              task.status == SyncStatus.downloading ||
              task.status == SyncStatus.paused,
        )
        .toList();
    return Right(activeTasks);
  }

  @override
  Future<Either<Failure, SyncTask>> getSyncTask(String taskId) async {
    final index = _taskIndex(taskId);
    if (index == -1) {
      return const Left(ValidationFailure('Sync task not found.'));
    }
    return Right(_tasks[index]);
  }

  @override
  Stream<Either<Failure, SyncTask>> watchSyncTask(String taskId) async* {
    yield await getSyncTask(taskId);
    yield* _taskUpdates.stream.where(
      (event) => event.fold((_) => false, (task) => task.id == taskId),
    );
  }

  @override
  Future<Either<Failure, void>> deleteSyncTask(String taskId) async {
    _tasks.removeWhere((task) => task.id == taskId);
    return const Right(null);
  }

  @override
  Future<Either<Failure, String>> downloadMedia({
    required String mediaId,
    required String taskId,
    required void Function(int received, int total) onProgress,
  }) async {
    final index = _taskIndex(taskId);
    if (index == -1) {
      return const Left(ValidationFailure('Sync task not found.'));
    }

    onProgress(0, 1);
    final updateResult = _updateTask(
      taskId,
      status: SyncStatus.completed,
      progress: 1.0,
      completedAt: DateTime.now(),
    );
    return updateResult.fold(Left.new, (_) {
      onProgress(1, 1);
      return Right('/downloads/$mediaId');
    });
  }
}
