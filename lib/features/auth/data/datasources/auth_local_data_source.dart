import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';

abstract class AuthLocalDataSource {
  Future<ServerConnection?> getCurrentConnection();
  Future<void> saveConnection(ServerConnection connection);
  Future<void> clearConnection();
}

/// Development-only cache for auth data that resets on app restart.
class InMemoryAuthLocalDataSource implements AuthLocalDataSource {
  ServerConnection? _connection;

  @override
  Future<void> clearConnection() async {
    _connection = null;
  }

  @override
  Future<ServerConnection?> getCurrentConnection() async {
    return _connection;
  }

  @override
  Future<void> saveConnection(ServerConnection connection) async {
    _connection = connection;
  }
}
