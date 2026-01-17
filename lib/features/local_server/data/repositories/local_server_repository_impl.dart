import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/local_server/domain/entities/local_server_status.dart';
import 'package:jellyfin_local_mirror/features/local_server/domain/repositories/local_server_repository.dart';

class LocalServerRepositoryImpl implements LocalServerRepository {
  static const int _defaultPort = 8096;
  static const Duration _startupDelay = Duration(milliseconds: 200);
  LocalServerStatus _status = const LocalServerStatus(
    state: LocalServerState.stopped,
  );
  final StreamController<Either<Failure, LocalServerStatus>> _statusUpdates =
      StreamController<Either<Failure, LocalServerStatus>>.broadcast(
        sync: false,
      );

  LocalServerStatus _emitStatus(LocalServerStatus status) {
    _status = status;
    _statusUpdates.add(Right(status));
    return status;
  }

  LocalServerStatus _withBaseUrl(LocalServerStatus status) {
    if (status.port == null) {
      return status.copyWith(baseUrl: null);
    }
    return status.copyWith(baseUrl: 'http://localhost:${status.port}');
  }

  @override
  Future<Either<Failure, LocalServerStatus>> getStatus() async {
    return Right(_status);
  }

  @override
  Stream<Either<Failure, LocalServerStatus>> watchStatus() async* {
    yield await getStatus();
    yield* _statusUpdates.stream;
  }

  @override
  Future<Either<Failure, LocalServerStatus>> startServer({int? port}) async {
    if (_status.state == LocalServerState.running ||
        _status.state == LocalServerState.starting) {
      return Right(_status);
    }

    final starting = _emitStatus(
      _withBaseUrl(
        LocalServerStatus(
          state: LocalServerState.starting,
          port: port ?? _defaultPort,
        ),
      ),
    );

    await Future<void>.delayed(_startupDelay);
    final running = _emitStatus(
      starting.copyWith(state: LocalServerState.running),
    );
    return Right(running);
  }

  @override
  Future<Either<Failure, LocalServerStatus>> stopServer() async {
    if (_status.state == LocalServerState.stopped ||
        _status.state == LocalServerState.stopping) {
      return Right(_status);
    }

    _emitStatus(_status.copyWith(state: LocalServerState.stopping));

    final stopped = _emitStatus(
      const LocalServerStatus(state: LocalServerState.stopped),
    );
    return Right(stopped);
  }

  @override
  Future<void> dispose() async {
    if (_status.state != LocalServerState.stopped) {
      await stopServer();
    }
    await _statusUpdates.close();
  }
}
