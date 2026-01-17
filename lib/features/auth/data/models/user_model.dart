import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/user.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

@freezed
abstract class UserModel with _$UserModel {
  const factory UserModel({
    required String id,
    required String name,
    String? serverId,
    String? primaryImageTag,
    @Default(false) bool hasPassword,
    @Default(false) bool hasConfiguredPassword,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  factory UserModel.fromEntity(User user) {
    return UserModel(
      id: user.id,
      name: user.name,
      serverId: user.serverId,
      primaryImageTag: user.primaryImageTag,
      hasPassword: user.hasPassword,
      hasConfiguredPassword: user.hasConfiguredPassword,
    );
  }
}

extension UserModelMapper on UserModel {
  User toEntity() {
    return User(
      id: id,
      name: name,
      serverId: serverId,
      primaryImageTag: primaryImageTag,
      hasPassword: hasPassword,
      hasConfiguredPassword: hasConfiguredPassword,
    );
  }
}
