import 'dart:convert';
import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/user.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final Random _random = Random.secure();
  ServerConnection? _currentConnection;

  String _generateId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64Url.encode(bytes);
  }

  @override
  Future<Either<Failure, ServerConnection>> authenticate({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    if (serverUrl.isEmpty || username.isEmpty || password.isEmpty) {
      return const Left(
        ValidationFailure('Server URL, username, and password are required.'),
      );
    }

    final host = Uri.tryParse(serverUrl)?.host;
    final connectionId = _generateId();
    final userId = _generateId();
    final connection = ServerConnection(
      id: connectionId,
      name: (host != null && host.isNotEmpty) ? host : serverUrl,
      url: serverUrl,
      userId: userId,
      accessToken: null,
      lastConnected: DateTime.now(),
      isActive: true,
    );

    _currentConnection = connection;
    return Right(connection);
  }

  @override
  Future<Either<Failure, ServerConnection>> connectToServer({
    required String url,
    required String username,
    required String password,
  }) async {
    return authenticate(
      serverUrl: url,
      username: username,
      password: password,
    );
  }

  @override
  Future<Either<Failure, ServerConnection?>> getCurrentConnection() async {
    return Right(_currentConnection);
  }

  @override
  Future<Either<Failure, List<User>>> getUsers(String serverUrl) async {
    final serverId = Uri.tryParse(serverUrl)?.host ?? serverUrl;
    return Right([
      User(
        id: _generateId(),
        name: 'Local User',
        serverId: serverId,
        hasPassword: true,
        hasConfiguredPassword: true,
      ),
    ]);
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
