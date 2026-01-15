import 'package:equatable/equatable.dart';

/// Represents a Jellyfin server connection
class ServerConnection extends Equatable {
  final String id;
  final String name;
  final String url;
  final String? userId;
  final String? accessToken;
  final DateTime? lastConnected;
  final bool isActive;

  const ServerConnection({
    required this.id,
    required this.name,
    required this.url,
    this.userId,
    this.accessToken,
    this.lastConnected,
    this.isActive = false,
  });

  ServerConnection copyWith({
    String? id,
    String? name,
    String? url,
    String? userId,
    String? accessToken,
    DateTime? lastConnected,
    bool? isActive,
  }) {
    return ServerConnection(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      userId: userId ?? this.userId,
      accessToken: accessToken ?? this.accessToken,
      lastConnected: lastConnected ?? this.lastConnected,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        url,
        userId,
        accessToken,
        lastConnected,
        isActive,
      ];
}
