import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:jellyfin_local_mirror/core/network/jellyfin_api_client.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/core/settings/app_settings.dart';
import 'package:jellyfin_local_mirror/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';
import 'package:jellyfin_local_mirror/features/sync/data/downloads/sync_download_manager.dart';
import 'package:jellyfin_local_mirror/features/sync/data/storage/sync_storage_manager.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/entities/sync_task.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/repositories/sync_repository.dart';

class SyncRepositoryImpl implements SyncRepository {
  static final Random _random = Random.secure();
  // Pause timeout: 40 cycles * 150ms ≈ 6 seconds.
  static const Duration _pausePollInterval = Duration(milliseconds: 150);
  static const int _pausePollLimit = 40;
  final SyncStorageManager _storageManager = SyncStorageManager();
  final AppSettings _settings;
  final AuthLocalDataSource _authLocalDataSource;
  final JellyfinApiClient _apiClient;
  final String _deviceId;
  late final SyncDownloadManager _downloadManager;
  final List<SyncTask> _tasks = [];
  final _taskUpdates = StreamController<Either<Failure, SyncTask>>.broadcast();

  SyncRepositoryImpl({
    required AppSettings settings,
    required AuthLocalDataSource authLocalDataSource,
    required JellyfinApiClient apiClient,
  }) : _settings = settings,
       _authLocalDataSource = authLocalDataSource,
       _apiClient = apiClient,
       _deviceId = _generateId() {
    _downloadManager = SyncDownloadManager(performDownload: _performDownload);
  }

  static String _generateId() {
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

  Future<bool> _ensureActiveDownload(SyncDownloadRequest request) async {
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
      await Future<void>.delayed(_pausePollInterval);
    }

    const message = 'Sync task paused too long.';
    _failTask(request.taskId, message);
    if (!request.completer.isCompleted) {
      request.completer.complete(Left(ValidationFailure(message)));
    }
    return false;
  }

  Future<void> _performDownload(SyncDownloadRequest request) async {
    final connection = await _authLocalDataSource.getCurrentConnection();
    if (connection == null) {
      const failure = AuthenticationFailure('No active server connection.');
      _failTask(request.taskId, failure.message);
      if (!request.completer.isCompleted) {
        request.completer.complete(Left(failure));
      }
      return;
    }
    if (connection.url.trim().isEmpty) {
      const failure = ValidationFailure('Server URL is missing.');
      _failTask(request.taskId, failure.message);
      if (!request.completer.isCompleted) {
        request.completer.complete(Left(failure));
      }
      return;
    }
    if (connection.accessToken == null || connection.accessToken!.isEmpty) {
      const failure = AuthenticationFailure('Access token is missing.');
      _failTask(request.taskId, failure.message);
      if (!request.completer.isCompleted) {
        request.completer.complete(Left(failure));
      }
      return;
    }

    final startResult = _updateTask(
      request.taskId,
      status: SyncStatus.downloading,
      progress: 0.0,
      totalBytes: 0,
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
      final response = await _apiClient.downloadItem(
        serverUrl: connection.url,
        deviceId: _deviceId,
        token: connection.accessToken!,
        itemId: request.mediaId,
      );
      final totalBytes = _parseContentLength(response.headers);
      _updateTask(
        request.taskId,
        totalBytes: totalBytes,
        downloadedBytes: 0,
      );

      final shouldContinue = await _ensureActiveDownload(request);
      if (!shouldContinue) {
        return;
      }

      final downloadRoot = await _settings.getEffectiveDownloadRoot();
      final fileName = _extractFileName(response.headers) ?? request.mediaName;
      final localPath = _storageManager.registerMedia(
        request.mediaId,
        fileName: fileName,
        downloadRoot: downloadRoot,
        mediaTitle: request.mediaTitle ?? request.mediaName,
        mediaType: request.mediaType,
        seriesName: request.seriesName,
        seasonNumber: request.seasonNumber,
      );
      request.onStart?.call(localPath);
      final file = File(localPath);
      await file.parent.create(recursive: true);

      final stream = response.data?.stream;
      if (stream == null) {
        throw StateError('Download stream missing.');
      }

      var downloaded = 0;
      final fileHandle = await file.open(mode: FileMode.write);
      try {
        await for (final chunk in stream) {
          final canContinue = await _ensureActiveDownload(request);
          if (!canContinue) {
            await fileHandle.close();
            if (file.existsSync()) {
              await file.delete();
            }
            return;
          }
          await fileHandle.writeFrom(chunk);
          downloaded += chunk.length;
          request.onProgress(downloaded, totalBytes);
          _updateTask(
            request.taskId,
            progress: totalBytes > 0 ? downloaded / totalBytes : 0.0,
            totalBytes: totalBytes,
            downloadedBytes: downloaded,
          );
        }
      } finally {
        await fileHandle.close();
      }

      final completionResult = _updateTask(
        request.taskId,
        status: SyncStatus.completed,
        progress: 1.0,
        totalBytes: totalBytes,
        downloadedBytes: downloaded,
        completedAt: DateTime.now(),
        localPath: localPath,
      );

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

  int _parseContentLength(Headers headers) {
    final value = headers.value('content-length');
    if (value == null) {
      return 0;
    }
    return int.tryParse(value) ?? 0;
  }

  String? _extractFileName(Headers headers) {
    final disposition = headers.value('content-disposition');
    if (disposition == null) {
      return null;
    }
    final utf8Match = RegExp(
      r"filename\*=UTF-8''([^;]+)",
    ).firstMatch(disposition);
    if (utf8Match != null) {
      return Uri.decodeFull(utf8Match.group(1)!);
    }
    final quotedMatch = RegExp(r'filename="([^"]+)"').firstMatch(disposition);
    if (quotedMatch != null) {
      return quotedMatch.group(1);
    }
    final plainMatch = RegExp(r'filename=([^;]+)').firstMatch(disposition);
    return plainMatch?.group(1)?.trim();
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
      _storageManager.removeMedia(mediaId);
    }
    _tasks.removeWhere((task) => task.id == taskId);
    _downloadManager.removeQueuedTask(taskId);
    return const Right(null);
  }

  @override
  Future<Either<Failure, String>> downloadMedia({
    required String mediaId,
    required String taskId,
    required void Function(int received, int total) onProgress,
    MediaItem? mediaItem,
    void Function(String localPath)? onStart,
  }) async {
    final index = _taskIndex(taskId);
    if (index == -1) {
      return const Left(ValidationFailure('Sync task not found.'));
    }

    final completer = Completer<Either<Failure, String>>();
    _downloadManager.enqueue(
      SyncDownloadRequest(
        mediaId: mediaId,
        mediaName: _tasks[index].mediaName,
        mediaType: mediaItem?.type.name ?? _tasks[index].mediaType,
        mediaTitle: mediaItem?.name,
        seriesName: mediaItem?.seriesName,
        seasonNumber: mediaItem?.seasonNumber,
        taskId: taskId,
        onProgress: onProgress,
        onStart: onStart,
        completer: completer,
      ),
    );
    return completer.future;
  }
}
