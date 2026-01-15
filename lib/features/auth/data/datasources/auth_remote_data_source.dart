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

  Future<List<User>> getUsers(String serverUrl);
}

class JellyfinAuthRemoteDataSource implements AuthRemoteDataSource {
  JellyfinAuthRemoteDataSource({required JellyfinApiClient apiClient})
      : _apiClient = apiClient;

  final JellyfinApiClient _apiClient;
  static final Random _random = Random.secure();
  final String _deviceId = _generateId();
  String? _accessToken;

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
    final token = _readString(payload, ['AccessToken', 'accessToken']);
    final userData = asStringKeyedMap(payload['User'] ?? payload['user']);
    final userId = _readString(userData, ['Id', 'id']);
    final serverId = _readString(payload, ['ServerId', 'serverId']);
    _accessToken = token;

    final host = Uri.tryParse(serverUrl)?.host;
    return ServerConnectionModel(
      id: serverId ?? _generateId(),
      name: (host != null && host.isNotEmpty) ? host : serverUrl,
      url: serverUrl,
      userId: userId,
      accessToken: token,
      lastConnected: DateTime.now(),
      isActive: true,
    );
  }

  @override
  Future<List<User>> getUsers(String serverUrl) async {
    if (_accessToken == null || _accessToken!.isEmpty) {
      throw StateError(
        'Access token is missing. Please authenticate first before retrieving users.',
      );
    }
    final response = await _apiClient.getUsers(
      serverUrl: serverUrl,
      deviceId: _deviceId,
      token: _accessToken!,
    );
    return response.map(_mapUser).toList();
  }

  User _mapUser(Map<String, dynamic> json) {
    return UserModel(
      id: _readString(json, ['Id', 'id']) ?? '',
      name: _readString(json, ['Name', 'name']) ?? '',
      serverId: _readString(json, ['ServerId', 'serverId']),
      primaryImageTag:
          _readString(json, ['PrimaryImageTag', 'primaryImageTag']),
      hasPassword: _readBool(json, ['HasPassword', 'hasPassword']),
      hasConfiguredPassword: _readBool(
        json,
        ['HasConfiguredPassword', 'hasConfiguredPassword'],
      ),
    );
  }

  static String? _readString(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  static bool _readBool(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is bool) {
        return value;
      }
    }
    return false;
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
