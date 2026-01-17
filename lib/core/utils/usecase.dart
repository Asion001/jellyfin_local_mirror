import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';

/// Base class for all use cases
/// Takes parameters of type [Params] and returns [Result] wrapped in Either
abstract class UseCase<Result, Params> {
  Future<Either<Failure, Result>> call(Params params);
}

/// Use case with no parameters
class NoParams extends Equatable {
  @override
  List<Object?> get props => [];
}
