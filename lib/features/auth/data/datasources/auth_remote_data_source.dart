import 'dart:convert';
import 'dart:math';

import 'package:jellyfin_local_mirror/core/network/jellyfin_api_client.dart';
import 'package:jellyfin_local_mirror/core/utils/map_utils.dart';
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

  Future<List<User>> getUsers(String serverUrl, {String? accessToken});
}

class JellyfinAuthRemoteDataSource implements AuthRemoteDataSource {
  JellyfinAuthRemoteDataSource({
    required JellyfinApiClient apiClient,
    String? deviceId,
  }) : _apiClient = apiClient,
       _deviceId = deviceId ?? _generateId();

  final JellyfinApiClient _apiClient;
  static final Random _random = Random.secure();
  final String _deviceId;

  static String _generateId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return base64Url.encode(bytes);
  }

  @override
  Future<ServerConnection> authenticate({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    final payload = await _apiClient.authenticateByName(
      serverUrl: serverUrl,
      username: username,
      password: password,
      deviceId: _deviceId,
    );
    final token = readString(payload, ['AccessToken', 'accessToken']);
    final userData = asStringKeyedMap(payload['User'] ?? payload['user']);
    final userId = readString(userData, ['Id', 'id']);
    final serverId = readString(payload, ['ServerId', 'serverId']);
    if (token == null || token.isEmpty || userId == null || userId.isEmpty) {
      throw StateError('Authentication response missing required fields.');
    }

    final host = Uri.tryParse(serverUrl)?.host;
    return ServerConnectionModel(
      id: serverId ?? _generateId(),
      name: (host != null && host.isNotEmpty) ? host : serverUrl,
      url: serverUrl,
      userId: userId,
      accessToken: token,
      lastConnected: DateTime.now(),
      isActive: true,
    ).toEntity();
  }

  @override
  Future<List<User>> getUsers(
    String serverUrl, {
    String? accessToken,
  }) async {
    if (accessToken == null || accessToken.isEmpty) {
      throw StateError(
        'Access token is missing. Please authenticate first before retrieving users.',
      );
    }
    final response = await _apiClient.getUsers(
      serverUrl: serverUrl,
      deviceId: _deviceId,
      token: accessToken,
    );
    return response.map(_mapUser).toList();
  }

  User _mapUser(Map<String, dynamic> json) {
    final id = readString(json, ['Id', 'id']);
    final name = readString(json, ['Name', 'name']);
    if (id == null || id.isEmpty || name == null || name.isEmpty) {
      throw StateError('User payload missing required fields.');
    }
    return UserModel(
      id: id,
      name: name,
      serverId: readString(json, ['ServerId', 'serverId']),
      primaryImageTag: readString(json, ['PrimaryImageTag', 'primaryImageTag']),
      hasPassword: readBool(json, ['HasPassword', 'hasPassword']),
      hasConfiguredPassword: readBool(
        json,
        ['HasConfiguredPassword', 'hasConfiguredPassword'],
      ),
    ).toEntity();
  }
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
    ).toEntity();
  }

  @override
  Future<List<User>> getUsers(
    String serverUrl, {
    String? accessToken,
  }) async {
    final serverId = Uri.tryParse(serverUrl)?.host ?? serverUrl;
    return [
      UserModel(
        id: _generateId(),
        name: 'Local User',
        serverId: serverId,
        hasPassword: true,
        hasConfiguredPassword: true,
      ).toEntity(),
    ];
  }
}
