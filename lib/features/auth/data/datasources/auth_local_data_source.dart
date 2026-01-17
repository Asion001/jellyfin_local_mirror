import 'dart:convert';
import 'dart:io';

import 'package:jellyfin_local_mirror/features/auth/data/models/server_connection_model.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

abstract class AuthLocalDataSource {
  Future<ServerConnection?> getCurrentConnection();
  Future<List<ServerConnection>> getConnections();
  Future<void> saveConnection(ServerConnection connection);
  Future<void> setActiveConnection(String connectionId);
  Future<void> removeConnection(String connectionId);
  Future<void> clearConnection();
}

/// Temporary in-memory cache for auth data; clears on app restart.
class InMemoryAuthLocalDataSource implements AuthLocalDataSource {
  List<ServerConnection> _connections = [];
  String? _activeId;

  @override
  Future<void> clearConnection() async {
    if (_connections.isEmpty) {
      _activeId = null;
      return;
    }
    final activeId = _resolveActiveId(_connections, _activeId);
    if (activeId != null) {
      _connections = _connections
          .where((connection) => connection.id != activeId)
          .toList();
    } else {
      _connections = _connections.length > 1
          ? _connections.sublist(1)
          : <ServerConnection>[];
    }
    _activeId = _connections.isEmpty ? null : _connections.first.id;
    _connections = _applyActive(_connections, _activeId);
  }

  @override
  Future<ServerConnection?> getCurrentConnection() async {
    if (_connections.isEmpty) {
      return null;
    }
    final activeId = _resolveActiveId(_connections, _activeId);
    if (activeId == null) {
      return _connections.first;
    }
    return _connections.firstWhere(
      (connection) => connection.id == activeId,
      orElse: () => _connections.first,
    );
  }

  @override
  Future<List<ServerConnection>> getConnections() async {
    return _connections;
  }

  @override
  Future<void> saveConnection(ServerConnection connection) async {
    final existingIndex = _connections.indexWhere(
      (current) => current.id == connection.id,
    );
    if (existingIndex >= 0) {
      _connections[existingIndex] = connection;
    } else {
      _connections.add(connection);
    }
    _activeId = connection.id;
    _connections = _applyActive(_connections, _activeId);
  }

  @override
  Future<void> setActiveConnection(String connectionId) async {
    if (_connections.isEmpty) {
      return;
    }
    _activeId = connectionId;
    _connections = _applyActive(_connections, _activeId);
  }

  @override
  Future<void> removeConnection(String connectionId) async {
    if (_connections.isEmpty) {
      return;
    }
    _connections = _connections
        .where((connection) => connection.id != connectionId)
        .toList();
    if (_activeId == connectionId) {
      _activeId = _connections.isEmpty ? null : _connections.first.id;
    }
    _connections = _applyActive(_connections, _activeId);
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
    final storage = await _readStorage();
    if (storage.connections.isEmpty) {
      return;
    }
    final activeId = _resolveActiveId(
      storage.connections,
      storage.activeId,
    );
    final remaining = activeId == null
        ? <ServerConnection>[]
        : storage.connections
              .where((connection) => connection.id != activeId)
              .toList();
    final nextActiveId = remaining.isEmpty ? null : remaining.first.id;
    await _writeStorage(
      _AuthStorage(
        connections: _applyActive(remaining, nextActiveId),
        activeId: nextActiveId,
      ),
    );
  }

  @override
  Future<ServerConnection?> getCurrentConnection() async {
    final storage = await _readStorage();
    if (storage.connections.isEmpty) {
      return null;
    }
    final activeId = _resolveActiveId(storage.connections, storage.activeId);
    if (activeId == null) {
      return storage.connections.first;
    }
    return storage.connections.firstWhere(
      (connection) => connection.id == activeId,
      orElse: () => storage.connections.first,
    );
  }

  @override
  Future<List<ServerConnection>> getConnections() async {
    final storage = await _readStorage();
    return storage.connections;
  }

  @override
  Future<void> saveConnection(ServerConnection connection) async {
    final storage = await _readStorage();
    final existingIndex = storage.connections.indexWhere(
      (current) => current.id == connection.id,
    );
    final updatedConnections = [...storage.connections];
    if (existingIndex >= 0) {
      updatedConnections[existingIndex] = connection;
    } else {
      updatedConnections.add(connection);
    }
    final activeId = connection.id;
    await _writeStorage(
      _AuthStorage(
        connections: _applyActive(updatedConnections, activeId),
        activeId: activeId,
      ),
    );
  }

  @override
  Future<void> setActiveConnection(String connectionId) async {
    final storage = await _readStorage();
    if (storage.connections.isEmpty) {
      return;
    }
    await _writeStorage(
      _AuthStorage(
        connections: _applyActive(storage.connections, connectionId),
        activeId: connectionId,
      ),
    );
  }

  @override
  Future<void> removeConnection(String connectionId) async {
    final storage = await _readStorage();
    if (storage.connections.isEmpty) {
      return;
    }
    final updated = storage.connections
        .where((connection) => connection.id != connectionId)
        .toList();
    final activeId = storage.activeId == connectionId
        ? (updated.isEmpty ? null : updated.first.id)
        : storage.activeId;
    await _writeStorage(
      _AuthStorage(
        connections: _applyActive(updated, activeId),
        activeId: activeId,
      ),
    );
  }

  Future<_AuthStorage> _readStorage() async {
    try {
      final file = await _getFile();
      if (!file.existsSync()) {
        return _AuthStorage.empty();
      }
      final contents = await file.readAsString();
      if (contents.trim().isEmpty) {
        return _AuthStorage.empty();
      }
      final raw = jsonDecode(contents);
      if (raw is Map<String, dynamic>) {
        if (raw['connections'] is List) {
          final connections = _parseConnections(raw['connections']);
          final activeId = raw['activeId']?.toString();
          return _AuthStorage(
            connections: _applyActive(connections, activeId),
            activeId: _resolveActiveId(connections, activeId),
          );
        }
        final connection = ServerConnectionModel.fromJson(raw).toEntity();
        return _AuthStorage(
          connections: _applyActive([connection], connection.id),
          activeId: connection.id,
        );
      }
      if (raw is Map) {
        final normalized = raw.map(
          (key, value) => MapEntry(key.toString(), value),
        );
        if (normalized['connections'] is List) {
          final connections = _parseConnections(normalized['connections']);
          final activeId = normalized['activeId']?.toString();
          return _AuthStorage(
            connections: _applyActive(connections, activeId),
            activeId: _resolveActiveId(connections, activeId),
          );
        }
        final connection = ServerConnectionModel.fromJson(
          normalized,
        ).toEntity();
        return _AuthStorage(
          connections: _applyActive([connection], connection.id),
          activeId: connection.id,
        );
      }
      if (raw is List) {
        final connections = _parseConnections(raw);
        final activeId = _resolveActiveId(connections, null);
        return _AuthStorage(
          connections: _applyActive(connections, activeId),
          activeId: activeId,
        );
      }
    } catch (_) {
      return _AuthStorage.empty();
    }
    return _AuthStorage.empty();
  }

  List<ServerConnection> _parseConnections(Object? raw) {
    if (raw is! List) {
      return [];
    }
    final connections = <ServerConnection>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        connections.add(ServerConnectionModel.fromJson(item).toEntity());
        continue;
      }
      if (item is Map) {
        connections.add(
          ServerConnectionModel.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ).toEntity(),
        );
      }
    }
    return connections;
  }

  Future<void> _writeStorage(_AuthStorage storage) async {
    final file = await _getFile();
    if (storage.connections.isEmpty) {
      if (file.existsSync()) {
        await file.delete();
      }
      return;
    }
    final payload = {
      'activeId': storage.activeId,
      'connections': storage.connections
          .map(
            (connection) =>
                ServerConnectionModel.fromEntity(connection).toJson(),
          )
          .toList(),
    };
    await file.writeAsString(jsonEncode(payload), flush: true);
  }
}

class _AuthStorage {
  _AuthStorage({required this.connections, required this.activeId});

  final List<ServerConnection> connections;
  final String? activeId;

  factory _AuthStorage.empty() =>
      _AuthStorage(connections: const [], activeId: null);
}

List<ServerConnection> _applyActive(
  List<ServerConnection> connections,
  String? activeId,
) {
  if (connections.isEmpty) {
    return connections;
  }
  final resolvedActiveId = _resolveActiveId(connections, activeId);
  return connections
      .map(
        (connection) =>
            connection.copyWith(isActive: connection.id == resolvedActiveId),
      )
      .toList();
}

String? _resolveActiveId(
  List<ServerConnection> connections,
  String? activeId,
) {
  if (connections.isEmpty) {
    return null;
  }
  if (activeId != null &&
      connections.any((connection) => connection.id == activeId)) {
    return activeId;
  }
  for (final connection in connections) {
    if (connection.isActive) {
      return connection.id;
    }
  }
  return connections.first.id;
}
