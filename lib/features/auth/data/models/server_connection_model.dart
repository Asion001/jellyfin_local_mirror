import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';

class ServerConnectionModel extends ServerConnection {
  const ServerConnectionModel({
    required super.id,
    required super.name,
    required super.url,
    super.userId,
    super.accessToken,
    super.lastConnected,
    super.isActive = false,
  });

  factory ServerConnectionModel.fromJson(Map<String, dynamic> json) {
    return ServerConnectionModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      url: json['url'] as String? ?? '',
      userId: json['userId'] as String?,
      accessToken: json['accessToken'] as String?,
      lastConnected: _parseDateTime(json['lastConnected']),
      isActive: json['isActive'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'userId': userId,
      'accessToken': accessToken,
      'lastConnected': lastConnected?.toIso8601String(),
      'isActive': isActive,
    };
  }

  static DateTime? _parseDateTime(Object? value) {
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
