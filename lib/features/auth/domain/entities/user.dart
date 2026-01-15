import 'package:equatable/equatable.dart';

/// Represents a user in the Jellyfin system
class User extends Equatable {
  final String id;
  final String name;
  final String? serverId;
  final String? primaryImageTag;
  final bool hasPassword;
  final bool hasConfiguredPassword;

  const User({
    required this.id,
    required this.name,
    this.serverId,
    this.primaryImageTag,
    this.hasPassword = false,
    this.hasConfiguredPassword = false,
  });

  User copyWith({
    String? id,
    String? name,
    String? serverId,
    String? primaryImageTag,
    bool? hasPassword,
    bool? hasConfiguredPassword,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      serverId: serverId ?? this.serverId,
      primaryImageTag: primaryImageTag ?? this.primaryImageTag,
      hasPassword: hasPassword ?? this.hasPassword,
      hasConfiguredPassword: hasConfiguredPassword ?? this.hasConfiguredPassword,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        serverId,
        primaryImageTag,
        hasPassword,
        hasConfiguredPassword,
      ];
}
