import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/local_server/domain/entities/local_server_status.dart';

abstract class LocalServerRepository {
  Future<Either<Failure, LocalServerStatus>> getStatus();
  Stream<Either<Failure, LocalServerStatus>> watchStatus();
  Future<Either<Failure, LocalServerStatus>> startServer({int? port});
  Future<Either<Failure, LocalServerStatus>> stopServer();
  Future<void> dispose();
}
