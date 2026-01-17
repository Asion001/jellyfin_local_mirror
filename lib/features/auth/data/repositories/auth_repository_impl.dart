import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:jellyfin_local_mirror/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/user.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AuthLocalDataSource localDataSource,
  }) : _remoteDataSource = remoteDataSource,
       _localDataSource = localDataSource;

  final AuthRemoteDataSource _remoteDataSource;
  final AuthLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, ServerConnection>> authenticate({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    try {
      final connection = await _remoteDataSource.authenticate(
        serverUrl: serverUrl,
        username: username,
        password: password,
      );
      await _localDataSource.saveConnection(connection);
      return Right(connection);
    } catch (_) {
      return const Left(AuthenticationFailure('Authentication failed.'));
    }
  }

  @override
  Future<Either<Failure, ServerConnection>> connectToServer({
    required String url,
    required String username,
    required String password,
  }) async {
    return authenticate(serverUrl: url, username: username, password: password);
  }

  @override
  Future<Either<Failure, ServerConnection?>> getCurrentConnection() async {
    final connection = await _localDataSource.getCurrentConnection();
    return Right(connection);
  }

  @override
  Future<Either<Failure, List<ServerConnection>>> getConnections() async {
    final connections = await _localDataSource.getConnections();
    return Right(connections);
  }

  @override
  Future<Either<Failure, ServerConnection>> setActiveConnection(
    String connectionId,
  ) async {
    await _localDataSource.setActiveConnection(connectionId);
    final connection = await _localDataSource.getCurrentConnection();
    if (connection == null) {
      return const Left(AuthenticationFailure('No active connection found.'));
    }
    return Right(connection);
  }

  @override
  Future<Either<Failure, void>> removeConnection(String connectionId) async {
    await _localDataSource.removeConnection(connectionId);
    return const Right(null);
  }

  @override
  Future<Either<Failure, List<User>>> getUsers(String serverUrl) async {
    try {
      final connection = await _localDataSource.getCurrentConnection();
      final users = await _remoteDataSource.getUsers(
        serverUrl,
        accessToken: connection?.accessToken,
      );
      return Right(users);
    } catch (_) {
      return const Left(ServerFailure('Failed to load users.'));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    await _localDataSource.clearConnection();
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> saveConnection(
    ServerConnection connection,
  ) async {
    await _localDataSource.saveConnection(connection);
    return const Right(null);
  }

  @override
  Future<Either<Failure, bool>> verifyConnection(String serverUrl) async {
    if (serverUrl.isEmpty) {
      return const Left(ValidationFailure('Server URL is required.'));
    }

    return const Right(true);
  }
}
