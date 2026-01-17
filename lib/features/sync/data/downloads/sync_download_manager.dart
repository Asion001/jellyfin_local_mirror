import 'dart:async';
import 'dart:collection';

import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';

class SyncDownloadManager {
  final Queue<SyncDownloadRequest> _queue = Queue<SyncDownloadRequest>();
  final Future<void> Function(SyncDownloadRequest request) _performDownload;
  bool _isDownloading = false;

  SyncDownloadManager({
    required Future<void> Function(SyncDownloadRequest request) performDownload,
  }) : _performDownload = performDownload;

  Future<Either<Failure, String>> enqueue(SyncDownloadRequest request) {
    _queue.add(request);
    _processQueue();
    return request.completer.future;
  }

  void removeQueuedTask(String taskId) {
    _queue.removeWhere((request) => request.taskId == taskId);
  }

  void _processQueue() {
    if (_isDownloading || _queue.isEmpty) {
      return;
    }

    final request = _queue.removeFirst();
    _isDownloading = true;
    _performDownload(request).whenComplete(() {
      _isDownloading = false;
      _processQueue();
    });
  }
}

class SyncDownloadRequest {
  final String mediaId;
  final String mediaName;
  final String? mediaType;
  final String? mediaTitle;
  final String? seriesName;
  final int? seasonNumber;
  final String taskId;
  final void Function(int received, int total) onProgress;
  final void Function(String localPath)? onStart;
  final Completer<Either<Failure, String>> completer;

  SyncDownloadRequest({
    required this.mediaId,
    required this.mediaName,
    this.mediaType,
    this.mediaTitle,
    this.seriesName,
    this.seasonNumber,
    required this.taskId,
    required this.onProgress,
    this.onStart,
    required this.completer,
  });
}
