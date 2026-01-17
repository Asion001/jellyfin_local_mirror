// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'server_connection_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ServerConnectionModel {

 String get id; String get name; String get url; String? get userId; String? get accessToken; DateTime? get lastConnected; bool get isActive;
/// Create a copy of ServerConnectionModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ServerConnectionModelCopyWith<ServerConnectionModel> get copyWith => _$ServerConnectionModelCopyWithImpl<ServerConnectionModel>(this as ServerConnectionModel, _$identity);

  /// Serializes this ServerConnectionModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ServerConnectionModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.url, url) || other.url == url)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken)&&(identical(other.lastConnected, lastConnected) || other.lastConnected == lastConnected)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,url,userId,accessToken,lastConnected,isActive);

@override
String toString() {
  return 'ServerConnectionModel(id: $id, name: $name, url: $url, userId: $userId, accessToken: $accessToken, lastConnected: $lastConnected, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class $ServerConnectionModelCopyWith<$Res>  {
  factory $ServerConnectionModelCopyWith(ServerConnectionModel value, $Res Function(ServerConnectionModel) _then) = _$ServerConnectionModelCopyWithImpl;
@useResult
$Res call({
 String id, String name, String url, String? userId, String? accessToken, DateTime? lastConnected, bool isActive
});




}
/// @nodoc
class _$ServerConnectionModelCopyWithImpl<$Res>
    implements $ServerConnectionModelCopyWith<$Res> {
  _$ServerConnectionModelCopyWithImpl(this._self, this._then);

  final ServerConnectionModel _self;
  final $Res Function(ServerConnectionModel) _then;

/// Create a copy of ServerConnectionModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? url = null,Object? userId = freezed,Object? accessToken = freezed,Object? lastConnected = freezed,Object? isActive = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,accessToken: freezed == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String?,lastConnected: freezed == lastConnected ? _self.lastConnected : lastConnected // ignore: cast_nullable_to_non_nullable
as DateTime?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [ServerConnectionModel].
extension ServerConnectionModelPatterns on ServerConnectionModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ServerConnectionModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ServerConnectionModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ServerConnectionModel value)  $default,){
final _that = this;
switch (_that) {
case _ServerConnectionModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ServerConnectionModel value)?  $default,){
final _that = this;
switch (_that) {
case _ServerConnectionModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String url,  String? userId,  String? accessToken,  DateTime? lastConnected,  bool isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ServerConnectionModel() when $default != null:
return $default(_that.id,_that.name,_that.url,_that.userId,_that.accessToken,_that.lastConnected,_that.isActive);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String url,  String? userId,  String? accessToken,  DateTime? lastConnected,  bool isActive)  $default,) {final _that = this;
switch (_that) {
case _ServerConnectionModel():
return $default(_that.id,_that.name,_that.url,_that.userId,_that.accessToken,_that.lastConnected,_that.isActive);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String url,  String? userId,  String? accessToken,  DateTime? lastConnected,  bool isActive)?  $default,) {final _that = this;
switch (_that) {
case _ServerConnectionModel() when $default != null:
return $default(_that.id,_that.name,_that.url,_that.userId,_that.accessToken,_that.lastConnected,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ServerConnectionModel implements ServerConnectionModel {
  const _ServerConnectionModel({required this.id, required this.name, required this.url, this.userId, this.accessToken, this.lastConnected, this.isActive = false});
  factory _ServerConnectionModel.fromJson(Map<String, dynamic> json) => _$ServerConnectionModelFromJson(json);

@override final  String id;
@override final  String name;
@override final  String url;
@override final  String? userId;
@override final  String? accessToken;
@override final  DateTime? lastConnected;
@override@JsonKey() final  bool isActive;

/// Create a copy of ServerConnectionModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ServerConnectionModelCopyWith<_ServerConnectionModel> get copyWith => __$ServerConnectionModelCopyWithImpl<_ServerConnectionModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ServerConnectionModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ServerConnectionModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.url, url) || other.url == url)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.accessToken, accessToken) || other.accessToken == accessToken)&&(identical(other.lastConnected, lastConnected) || other.lastConnected == lastConnected)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,url,userId,accessToken,lastConnected,isActive);

@override
String toString() {
  return 'ServerConnectionModel(id: $id, name: $name, url: $url, userId: $userId, accessToken: $accessToken, lastConnected: $lastConnected, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$ServerConnectionModelCopyWith<$Res> implements $ServerConnectionModelCopyWith<$Res> {
  factory _$ServerConnectionModelCopyWith(_ServerConnectionModel value, $Res Function(_ServerConnectionModel) _then) = __$ServerConnectionModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String url, String? userId, String? accessToken, DateTime? lastConnected, bool isActive
});




}
/// @nodoc
class __$ServerConnectionModelCopyWithImpl<$Res>
    implements _$ServerConnectionModelCopyWith<$Res> {
  __$ServerConnectionModelCopyWithImpl(this._self, this._then);

  final _ServerConnectionModel _self;
  final $Res Function(_ServerConnectionModel) _then;

/// Create a copy of ServerConnectionModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? url = null,Object? userId = freezed,Object? accessToken = freezed,Object? lastConnected = freezed,Object? isActive = null,}) {
  return _then(_ServerConnectionModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,accessToken: freezed == accessToken ? _self.accessToken : accessToken // ignore: cast_nullable_to_non_nullable
as String?,lastConnected: freezed == lastConnected ? _self.lastConnected : lastConnected // ignore: cast_nullable_to_non_nullable
as DateTime?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
