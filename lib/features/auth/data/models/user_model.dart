import 'package:jellyfin_local_mirror/features/auth/domain/entities/user.dart';

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.name,
    super.serverId,
    super.primaryImageTag,
    super.hasPassword = false,
    super.hasConfiguredPassword = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      serverId: json['serverId'] as String?,
      primaryImageTag: json['primaryImageTag'] as String?,
      hasPassword: json['hasPassword'] as bool? ?? false,
      hasConfiguredPassword: json['hasConfiguredPassword'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'serverId': serverId,
      'primaryImageTag': primaryImageTag,
      'hasPassword': hasPassword,
      'hasConfiguredPassword': hasConfiguredPassword,
    };
  }
}
