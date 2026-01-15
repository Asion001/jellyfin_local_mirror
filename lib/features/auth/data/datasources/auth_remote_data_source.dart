import 'dart:convert';
import 'dart:math';

import 'package:jellyfin_local_mirror/features/auth/data/models/server_connection_model.dart';
import 'package:jellyfin_local_mirror/features/auth/data/models/user_model.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/user.dart';

abstract class AuthRemoteDataSource {
  Future<ServerConnection> authenticate({
    required String serverUrl,
    required String username,
    required String password,
  });

  Future<List<User>> getUsers(String serverUrl);
}

class StubAuthRemoteDataSource implements AuthRemoteDataSource {
  static final Random _random = Random.secure();

  String _generateId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64Url.encode(bytes);
  }

  @override
  Future<ServerConnection> authenticate({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    final host = Uri.tryParse(serverUrl)?.host;
    final connectionId = _generateId();
    final userId = _generateId();
    return ServerConnectionModel(
      id: connectionId,
      name: (host != null && host.isNotEmpty) ? host : serverUrl,
      url: serverUrl,
      userId: userId,
      accessToken: null,
      lastConnected: DateTime.now(),
      isActive: true,
    );
  }

  @override
  Future<List<User>> getUsers(String serverUrl) async {
    final serverId = Uri.tryParse(serverUrl)?.host ?? serverUrl;
    return [
      UserModel(
        id: _generateId(),
        name: 'Local User',
        serverId: serverId,
        hasPassword: true,
        hasConfiguredPassword: true,
      ),
    ];
  }
}
