import 'dart:convert';
import 'dart:io';

import 'package:jellyfin_local_mirror/features/auth/data/models/server_connection_model.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

abstract class AuthLocalDataSource {
  Future<ServerConnection?> getCurrentConnection();
  Future<void> saveConnection(ServerConnection connection);
  Future<void> clearConnection();
}

/// Temporary in-memory cache for auth data; clears on app restart.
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

/// JSON config file-backed local storage for auth data.
class JsonFileAuthLocalDataSource implements AuthLocalDataSource {
  static const String _fileName = 'auth_config.json';
  File? _file;

  Future<File> _getFile() async {
    if (_file != null) {
      return _file!;
    }
    final directory = await getApplicationSupportDirectory();
    _file = File(path.join(directory.path, _fileName));
    return _file!;
  }

  @override
  Future<void> clearConnection() async {
    final file = await _getFile();
    if (file.existsSync()) {
      await file.delete();
    }
  }

  @override
  Future<ServerConnection?> getCurrentConnection() async {
    try {
      final file = await _getFile();
      if (!file.existsSync()) {
        return null;
      }
      final contents = await file.readAsString();
      if (contents.trim().isEmpty) {
        return null;
      }
      final raw = jsonDecode(contents);
      if (raw is Map<String, dynamic>) {
        return ServerConnectionModel.fromJson(raw).toEntity();
      }
      if (raw is Map) {
        return ServerConnectionModel.fromJson(
          raw.map((key, value) => MapEntry(key.toString(), value)),
        ).toEntity();
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<void> saveConnection(ServerConnection connection) async {
    final file = await _getFile();
    final model = ServerConnectionModel.fromEntity(connection);
    final payload = jsonEncode(model.toJson());
    await file.writeAsString(payload, flush: true);
  }
}
