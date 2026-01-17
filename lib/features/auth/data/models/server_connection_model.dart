import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';

part 'server_connection_model.freezed.dart';
part 'server_connection_model.g.dart';

@freezed
abstract class ServerConnectionModel with _$ServerConnectionModel {
  const factory ServerConnectionModel({
    required String id,
    required String name,
    required String url,
    String? userId,
    String? accessToken,
    DateTime? lastConnected,
    @Default(false) bool isActive,
  }) = _ServerConnectionModel;

  factory ServerConnectionModel.fromJson(Map<String, dynamic> json) =>
      _$ServerConnectionModelFromJson(json);

  factory ServerConnectionModel.fromEntity(ServerConnection connection) {
    return ServerConnectionModel(
      id: connection.id,
      name: connection.name,
      url: connection.url,
      userId: connection.userId,
      accessToken: connection.accessToken,
      lastConnected: connection.lastConnected,
      isActive: connection.isActive,
    );
  }
}

extension ServerConnectionModelMapper on ServerConnectionModel {
  ServerConnection toEntity() {
    return ServerConnection(
      id: id,
      name: name,
      url: url,
      userId: userId,
      accessToken: accessToken,
      lastConnected: lastConnected,
      isActive: isActive,
    );
  }
}
