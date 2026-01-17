import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:jellyfin_dart/jellyfin_dart.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/core/utils/usecase.dart';
import 'package:jellyfin_local_mirror/features/media/domain/entities/media_item.dart';
import 'package:jellyfin_local_mirror/features/media/domain/repositories/media_repository.dart';

@injectable
class GetMediaItemsUseCase
    implements UseCase<List<MediaItem>, GetMediaItemsParams> {
  final MediaRepository repository;

  GetMediaItemsUseCase(this.repository);

  @override
  Future<Either<Failure, List<MediaItem>>> call(
    GetMediaItemsParams params,
  ) async {
    return await repository.getMediaItems(
      parentId: params.parentId,
      includeItemTypes: params.includeItemTypes,
      limit: params.limit,
      startIndex: params.startIndex,
    );
  }
}

class GetMediaItemsParams extends Equatable {
  final String parentId;
  final List<BaseItemKind>? includeItemTypes;
  final int? limit;
  final int? startIndex;

  const GetMediaItemsParams({
    required this.parentId,
    this.includeItemTypes,
    this.limit,
    this.startIndex,
  });

  @override
  List<Object?> get props => [parentId, includeItemTypes, limit, startIndex];
}
