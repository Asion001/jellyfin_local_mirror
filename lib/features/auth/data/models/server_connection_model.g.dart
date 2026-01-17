// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_connection_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ServerConnectionModel _$ServerConnectionModelFromJson(
  Map<String, dynamic> json,
) => $checkedCreate('_ServerConnectionModel', json, ($checkedConvert) {
  final val = _ServerConnectionModel(
    id: $checkedConvert('id', (v) => v as String),
    name: $checkedConvert('name', (v) => v as String),
    url: $checkedConvert('url', (v) => v as String),
    userId: $checkedConvert('userId', (v) => v as String?),
    accessToken: $checkedConvert('accessToken', (v) => v as String?),
    lastConnected: $checkedConvert(
      'lastConnected',
      (v) => v == null ? null : DateTime.parse(v as String),
    ),
    isActive: $checkedConvert('isActive', (v) => v as bool? ?? false),
  );
  return val;
});

Map<String, dynamic> _$ServerConnectionModelToJson(
  _ServerConnectionModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'url': instance.url,
  'userId': instance.userId,
  'accessToken': instance.accessToken,
  'lastConnected': instance.lastConnected?.toIso8601String(),
  'isActive': instance.isActive,
};
