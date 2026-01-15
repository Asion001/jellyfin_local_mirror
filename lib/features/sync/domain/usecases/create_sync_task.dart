import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/core/utils/usecase.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/entities/sync_task.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/repositories/sync_repository.dart';

@injectable
class CreateSyncTaskUseCase implements UseCase<SyncTask, CreateSyncTaskParams> {
  final SyncRepository repository;

  CreateSyncTaskUseCase(this.repository);

  @override
  Future<Either<Failure, SyncTask>> call(CreateSyncTaskParams params) async {
    return await repository.createSyncTask(
      mediaId: params.mediaId,
      mediaName: params.mediaName,
      mediaType: params.mediaType,
    );
  }
}

class CreateSyncTaskParams extends Equatable {
  final String mediaId;
  final String mediaName;
  final String mediaType;

  const CreateSyncTaskParams({
    required this.mediaId,
    required this.mediaName,
    required this.mediaType,
  });

  @override
  List<Object?> get props => [mediaId, mediaName, mediaType];
}
