import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/sync/data/storage/sync_storage_manager.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/entities/sync_task.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/repositories/sync_repository.dart';

class SyncRepositoryImpl implements SyncRepository {
  static final Random _random = Random.secure();
  // Placeholder values to simulate short downloads in the in-memory stub.
  static const int _simulatedTotalBytes = 100;
  static const int _simulatedSteps = 5;
  static const Duration _simulatedStepDelay = Duration(milliseconds: 120);
  // Pause timeout: 40 cycles * 150ms ≈ 6 seconds.
  static const Duration _pausePollInterval = Duration(milliseconds: 150);
  static const int _pausePollLimit = 40;
  final SyncStorageManager _storageManager = SyncStorageManager();
  final List<SyncTask> _tasks = [];
  final _taskUpdates = StreamController<Either<Failure, SyncTask>>.broadcast();
  final Queue<_DownloadRequest> _downloadQueue = Queue<_DownloadRequest>();
  bool _isDownloading = false;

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
    int? totalBytes,
    int? downloadedBytes,
    String? errorMessage,
    DateTime? startedAt,
    DateTime? completedAt,
    String? localPath,
  }) {
    final index = _taskIndex(taskId);
    if (index == -1) {
      return const Left(ValidationFailure('Sync task not found.'));
    }

    final current = _tasks[index];
    final updated = current.copyWith(
      status: status ?? current.status,
      progress: progress ?? current.progress,
      totalBytes: totalBytes ?? current.totalBytes,
      downloadedBytes: downloadedBytes ?? current.downloadedBytes,
      errorMessage: errorMessage ?? current.errorMessage,
      startedAt: startedAt ?? current.startedAt,
      completedAt: completedAt ?? current.completedAt,
      localPath: localPath ?? current.localPath,
    );
    _tasks[index] = updated;
    _taskUpdates.add(Right(updated));
    return Right(updated);
  }

  Either<Failure, SyncTask> _failTask(String taskId, String message) {
    return _updateTask(
      taskId,
      status: SyncStatus.failed,
      errorMessage: message,
      completedAt: DateTime.now(),
    );
  }

  void _processQueue() {
    if (_isDownloading || _downloadQueue.isEmpty) {
      return;
    }

    final request = _downloadQueue.removeFirst();
    _isDownloading = true;
    _performDownload(request).whenComplete(() {
      _isDownloading = false;
      _processQueue();
    });
  }

  Future<bool> _ensureActiveDownload(_DownloadRequest request) async {
    var pauseCycles = 0;
    while (pauseCycles < _pausePollLimit) {
      final index = _taskIndex(request.taskId);
      if (index == -1) {
        if (!request.completer.isCompleted) {
          request.completer.complete(
            const Left(ValidationFailure('Sync task not found.')),
          );
        }
        return false;
      }

      final status = _tasks[index].status;
      if (status == SyncStatus.cancelled) {
        if (!request.completer.isCompleted) {
          request.completer.complete(
            const Left(ValidationFailure('Sync task cancelled.')),
          );
        }
        return false;
      }

      if (status != SyncStatus.paused) {
        return true;
      }

      pauseCycles += 1;
      await Future.delayed(_pausePollInterval);
    }

    const message = 'Sync task paused too long.';
    _failTask(request.taskId, message);
    if (!request.completer.isCompleted) {
      request.completer.complete(Left(ValidationFailure(message)));
    }
    return false;
  }

  Future<void> _performDownload(_DownloadRequest request) async {
    final startResult = _updateTask(
      request.taskId,
      status: SyncStatus.downloading,
      progress: 0.0,
      totalBytes: _simulatedTotalBytes,
      downloadedBytes: 0,
      errorMessage: null,
      startedAt: DateTime.now(),
    );

    final failure = startResult.fold((error) => error, (_) => null);
    if (failure != null) {
      request.completer.complete(Left(failure));
      return;
    }

    try {
      for (var step = 1; step <= _simulatedSteps; step++) {
        final shouldContinue = await _ensureActiveDownload(request);
        if (!shouldContinue) {
          return;
        }

        final downloaded = step == _simulatedSteps
            ? _simulatedTotalBytes
            : ((step / _simulatedSteps) * _simulatedTotalBytes).round();
        request.onProgress(downloaded, _simulatedTotalBytes);
        _updateTask(
          request.taskId,
          progress: downloaded / _simulatedTotalBytes,
          totalBytes: _simulatedTotalBytes,
          downloadedBytes: downloaded,
        );
        await Future.delayed(_simulatedStepDelay);
      }

      final localPath = _storageManager.registerMedia(
        request.mediaId,
        fileName: request.mediaName,
      );
      final completionResult = _updateTask(
        request.taskId,
        status: SyncStatus.completed,
        progress: 1.0,
        totalBytes: _simulatedTotalBytes,
        downloadedBytes: _simulatedTotalBytes,
        completedAt: DateTime.now(),
        localPath: localPath,
      );

      request.onProgress(_simulatedTotalBytes, _simulatedTotalBytes);
      if (!request.completer.isCompleted) {
        request.completer.complete(
          completionResult.fold(Left.new, (_) => Right(localPath)),
        );
      }
    } catch (error) {
      final message = 'Sync download failed: $error';
      _failTask(request.taskId, message);
      if (!request.completer.isCompleted) {
        request.completer.complete(Left(ValidationFailure(message)));
      }
    }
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
    final index = _taskIndex(taskId);
    if (index != -1) {
      final mediaId = _tasks[index].mediaId;
      if (_storageManager.getMediaPath(mediaId) != null) {
        _storageManager.removeMedia(mediaId);
      }
    }
    _tasks.removeWhere((task) => task.id == taskId);
    _downloadQueue.removeWhere((request) => request.taskId == taskId);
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

    final completer = Completer<Either<Failure, String>>();
    _downloadQueue.add(
      _DownloadRequest(
        mediaId: mediaId,
        mediaName: _tasks[index].mediaName,
        taskId: taskId,
        onProgress: onProgress,
        completer: completer,
      ),
    );
    _processQueue();
    return completer.future;
  }
}

class _DownloadRequest {
  final String mediaId;
  final String mediaName;
  final String taskId;
  final void Function(int received, int total) onProgress;
  final Completer<Either<Failure, String>> completer;

  _DownloadRequest({
    required this.mediaId,
    required this.mediaName,
    required this.taskId,
    required this.onProgress,
    required this.completer,
  });
}
