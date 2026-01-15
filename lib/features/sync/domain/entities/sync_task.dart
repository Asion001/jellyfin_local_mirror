import 'package:equatable/equatable.dart';

/// Status of a sync operation
enum SyncStatus {
  pending,
  downloading,
  completed,
  failed,
  paused,
  cancelled,
}

/// Represents a sync task for downloading media
class SyncTask extends Equatable {
  final String id;
  final String mediaId;
  final String mediaName;
  final String mediaType;
  final SyncStatus status;
  final double progress;
  final int? totalBytes;
  final int? downloadedBytes;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? localPath;

  const SyncTask({
    required this.id,
    required this.mediaId,
    required this.mediaName,
    required this.mediaType,
    required this.status,
    this.progress = 0.0,
    this.totalBytes,
    this.downloadedBytes,
    this.errorMessage,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
    this.localPath,
  });

  SyncTask copyWith({
    String? id,
    String? mediaId,
    String? mediaName,
    String? mediaType,
    SyncStatus? status,
    double? progress,
    int? totalBytes,
    int? downloadedBytes,
    String? errorMessage,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
    String? localPath,
  }) {
    return SyncTask(
      id: id ?? this.id,
      mediaId: mediaId ?? this.mediaId,
      mediaName: mediaName ?? this.mediaName,
      mediaType: mediaType ?? this.mediaType,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      totalBytes: totalBytes ?? this.totalBytes,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      localPath: localPath ?? this.localPath,
    );
  }

  @override
  List<Object?> get props => [
        id,
        mediaId,
        mediaName,
        mediaType,
        status,
        progress,
        totalBytes,
        downloadedBytes,
        errorMessage,
        createdAt,
        startedAt,
        completedAt,
        localPath,
      ];
}
