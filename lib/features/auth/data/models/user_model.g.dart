// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserModel _$UserModelFromJson(Map<String, dynamic> json) => $checkedCreate(
  '_UserModel',
  json,
  ($checkedConvert) {
    final val = _UserModel(
      id: $checkedConvert('id', (v) => v as String),
      name: $checkedConvert('name', (v) => v as String),
      serverId: $checkedConvert('serverId', (v) => v as String?),
      primaryImageTag: $checkedConvert('primaryImageTag', (v) => v as String?),
      hasPassword: $checkedConvert('hasPassword', (v) => v as bool? ?? false),
      hasConfiguredPassword: $checkedConvert(
        'hasConfiguredPassword',
        (v) => v as bool? ?? false,
      ),
    );
    return val;
  },
);

Map<String, dynamic> _$UserModelToJson(_UserModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'serverId': instance.serverId,
      'primaryImageTag': instance.primaryImageTag,
      'hasPassword': instance.hasPassword,
      'hasConfiguredPassword': instance.hasConfiguredPassword,
    };
