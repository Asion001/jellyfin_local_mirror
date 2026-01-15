import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/user.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({AuthRemoteDataSource? remoteDataSource})
      : _remoteDataSource = remoteDataSource ?? StubAuthRemoteDataSource();

  final AuthRemoteDataSource _remoteDataSource;
  ServerConnection? _currentConnection;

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
      _currentConnection = connection;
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
    return Right(_currentConnection);
  }

  @override
  Future<Either<Failure, List<User>>> getUsers(String serverUrl) async {
    try {
      final users = await _remoteDataSource.getUsers(serverUrl);
      return Right(users);
    } catch (_) {
      return const Left(ServerFailure('Failed to load users.'));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    _currentConnection = null;
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> saveConnection(
    ServerConnection connection,
  ) async {
    _currentConnection = connection;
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
