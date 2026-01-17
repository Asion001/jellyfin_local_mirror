import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jellyfin_local_mirror/core/di/injection.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/entities/sync_task.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/repositories/sync_repository.dart';

/// Sync page for managing download tasks
@RoutePage()
class SyncPage extends StatefulWidget {
  const SyncPage({super.key});

  @override
  State<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends State<SyncPage> {
  static const Duration _pollInterval = Duration(milliseconds: 800);
  late final SyncRepository _syncRepository = getIt<SyncRepository>();
  Timer? _poller;
  List<SyncTask> _tasks = [];
  String? _errorMessage;
  final Map<String, _SpeedSample> _speedSamples = {};
  final Map<String, double> _downloadSpeeds = {};

  @override
  void initState() {
    super.initState();
    _refreshTasks();
    _poller = Timer.periodic(_pollInterval, (_) => _refreshTasks());
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _refreshTasks() async {
    final result = await _syncRepository.getAllSyncTasks();
    if (!mounted) {
      return;
    }
    result.fold(
      (failure) {
        setState(() => _errorMessage = failure.message);
      },
      (tasks) {
        final now = DateTime.now();
        final updatedSpeeds = Map<String, double>.from(_downloadSpeeds);
        final updatedSamples = Map<String, _SpeedSample>.from(_speedSamples);
        for (final task in tasks) {
          final downloaded = task.downloadedBytes;
          if (downloaded == null) {
            updatedSpeeds.remove(task.id);
            updatedSamples.remove(task.id);
            continue;
          }
          final previous = updatedSamples[task.id];
          if (task.status == SyncStatus.downloading && previous != null) {
            final deltaBytes = downloaded - previous.bytes;
            final elapsedSeconds =
                now.difference(previous.timestamp).inMilliseconds / 1000.0;
            if (deltaBytes >= 0 && elapsedSeconds > 0) {
              updatedSpeeds[task.id] = deltaBytes / elapsedSeconds;
            }
          } else if (task.status != SyncStatus.downloading) {
            updatedSpeeds.remove(task.id);
          }
          updatedSamples[task.id] = _SpeedSample(
            bytes: downloaded,
            timestamp: now,
          );
        }
        setState(() {
          _tasks = tasks;
          _errorMessage = null;
          _downloadSpeeds
            ..clear()
            ..addAll(updatedSpeeds);
          _speedSamples
            ..clear()
            ..addAll(updatedSamples);
        });
      },
    );
  }

  Future<void> _pauseAll() async {
    for (final task in _tasks) {
      if (task.status == SyncStatus.downloading) {
        await _syncRepository.pauseSyncTask(task.id);
      }
    }
    await _refreshTasks();
  }

  Future<void> _resumeAll() async {
    for (final task in _tasks) {
      if (task.status == SyncStatus.paused) {
        await _syncRepository.resumeSyncTask(task.id);
      }
    }
    await _refreshTasks();
  }

  Future<void> _clearCompleted() async {
    final removable = _tasks.where(
      (task) =>
          task.status == SyncStatus.completed ||
          task.status == SyncStatus.cancelled ||
          task.status == SyncStatus.failed,
    );
    for (final task in removable) {
      await _syncRepository.deleteSyncTask(task.id);
    }
    await _refreshTasks();
  }

  List<SyncTask> _filterTasks(bool Function(SyncTask task) predicate) {
    return _tasks.where(predicate).toList();
  }

  @override
  Widget build(BuildContext context) {
    final activeTasks = _filterTasks(
      (task) =>
          task.status == SyncStatus.downloading ||
          task.status == SyncStatus.paused,
    );
    final queuedTasks = _filterTasks(
      (task) => task.status == SyncStatus.pending,
    );
    final completedTasks = _filterTasks(
      (task) =>
          task.status == SyncStatus.completed ||
          task.status == SyncStatus.failed ||
          task.status == SyncStatus.cancelled,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Downloads'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.router.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _clearCompleted,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshTasks,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_errorMessage != null) _ErrorBanner(message: _errorMessage!),
            _buildSectionHeader(
              context,
              'Active Downloads',
              activeTasks.length,
            ),
            const SizedBox(height: 12),
            if (activeTasks.isEmpty)
              _EmptySection(message: 'No active downloads')
            else
              ...activeTasks.map(
                (task) => _buildDownloadCard(
                  context,
                  task: task,
                  onPause: () => _syncRepository.pauseSyncTask(task.id),
                  onResume: () => _syncRepository.resumeSyncTask(task.id),
                  onCancel: () => _syncRepository.cancelSyncTask(task.id),
                ),
              ),
            const SizedBox(height: 24),
            _buildSectionHeader(context, 'Queued', queuedTasks.length),
            const SizedBox(height: 12),
            if (queuedTasks.isEmpty)
              _EmptySection(message: 'No queued downloads')
            else
              ...queuedTasks.map(
                (task) => _buildDownloadCard(
                  context,
                  task: task,
                  onPause: null,
                  onResume: () => _syncRepository.resumeSyncTask(task.id),
                  onCancel: () => _syncRepository.cancelSyncTask(task.id),
                ),
              ),
            const SizedBox(height: 24),
            _buildSectionHeader(context, 'Completed', completedTasks.length),
            const SizedBox(height: 12),
            if (completedTasks.isEmpty)
              _EmptySection(message: 'No completed downloads')
            else
              ...completedTasks.map(
                (task) => _buildDownloadCard(
                  context,
                  task: task,
                  onPause: null,
                  onResume: null,
                  onCancel: () => _syncRepository.deleteSyncTask(task.id),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            ElevatedButton.icon(
              onPressed: activeTasks.isEmpty ? null : _pauseAll,
              icon: const Icon(Icons.pause),
              label: const Text('Pause All'),
            ),
            ElevatedButton.icon(
              onPressed: queuedTasks.isEmpty && activeTasks.isEmpty
                  ? null
                  : _resumeAll,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Resume All'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, int count) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            count.toString(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDownloadCard(
    BuildContext context, {
    required SyncTask task,
    required Future<void> Function()? onPause,
    required Future<void> Function()? onResume,
    required Future<void> Function()? onCancel,
  }) {
    final progress = task.progress.clamp(0.0, 1.0);
    final isActive = task.status == SyncStatus.downloading;
    final speed = _downloadSpeeds[task.id];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    task.mediaName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (isActive && onPause != null)
                  IconButton(
                    icon: const Icon(Icons.pause_circle_outline),
                    onPressed: () async {
                      await onPause();
                      await _refreshTasks();
                    },
                  )
                else if (task.status == SyncStatus.paused && onResume != null)
                  IconButton(
                    icon: const Icon(Icons.play_circle_outline),
                    onPressed: () async {
                      await onResume();
                      await _refreshTasks();
                    },
                  ),
                if (onCancel != null)
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () async {
                      await onCancel();
                      await _refreshTasks();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _statusLabel(task),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ),
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Type: ${task.mediaType}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Size: ${_formatBytes(task.downloadedBytes)} / ${_formatBytes(task.totalBytes)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (isActive && speed != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Speed: ${_formatSpeed(speed)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (task.localPath != null && task.localPath!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Path: ${task.localPath}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.outline,
        ),
      ),
    );
  }
}

String _statusLabel(SyncTask task) {
  switch (task.status) {
    case SyncStatus.pending:
      return 'Queued';
    case SyncStatus.downloading:
      return 'Downloading';
    case SyncStatus.paused:
      return 'Paused';
    case SyncStatus.completed:
      return 'Completed';
    case SyncStatus.cancelled:
      return 'Cancelled';
    case SyncStatus.failed:
      return task.errorMessage ?? 'Failed';
  }
}

String _formatBytes(int? value) {
  if (value == null || value <= 0) {
    return '0 B';
  }
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var size = value.toDouble();
  var unitIndex = 0;
  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex += 1;
  }
  final precision = unitIndex == 0 ? 0 : 1;
  return '${size.toStringAsFixed(precision)} ${units[unitIndex]}';
}

String _formatSpeed(double bytesPerSecond) {
  if (bytesPerSecond <= 0) {
    return '0 B/s';
  }
  return '${_formatBytes(bytesPerSecond.round())}/s';
}

class _SpeedSample {
  const _SpeedSample({required this.bytes, required this.timestamp});

  final int bytes;
  final DateTime timestamp;
}
