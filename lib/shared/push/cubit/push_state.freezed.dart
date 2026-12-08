// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'push_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PushState {

/// Web-сборка. На native вся фича выключена.
 bool get isWeb;/// iPhone/iPad.
 bool get isIos;/// Запущено как установленное PWA.
 bool get isStandalone;/// Браузер поддерживает web push через FCM.
 bool get isSupported;/// Push включён на сервере (`GET /push/config`). `null` — неизвестно:
/// нет входа или конфиг не загрузился; тогда плашки и переключателя нет.
 bool? get serverEnabled; WebPushPermission get permission;/// Устройство зарегистрировано на сервере за текущим пользователем.
 bool get isRegistered;/// Пользователь выключил push на этом устройстве.
 bool get isDisabledByUser;
/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushStateCopyWith<PushState> get copyWith => _$PushStateCopyWithImpl<PushState>(this as PushState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushState&&(identical(other.isWeb, isWeb) || other.isWeb == isWeb)&&(identical(other.isIos, isIos) || other.isIos == isIos)&&(identical(other.isStandalone, isStandalone) || other.isStandalone == isStandalone)&&(identical(other.isSupported, isSupported) || other.isSupported == isSupported)&&(identical(other.serverEnabled, serverEnabled) || other.serverEnabled == serverEnabled)&&(identical(other.permission, permission) || other.permission == permission)&&(identical(other.isRegistered, isRegistered) || other.isRegistered == isRegistered)&&(identical(other.isDisabledByUser, isDisabledByUser) || other.isDisabledByUser == isDisabledByUser));
}


@override
int get hashCode => Object.hash(runtimeType,isWeb,isIos,isStandalone,isSupported,serverEnabled,permission,isRegistered,isDisabledByUser);

@override
String toString() {
  return 'PushState(isWeb: $isWeb, isIos: $isIos, isStandalone: $isStandalone, isSupported: $isSupported, serverEnabled: $serverEnabled, permission: $permission, isRegistered: $isRegistered, isDisabledByUser: $isDisabledByUser)';
}


}

/// @nodoc
abstract mixin class $PushStateCopyWith<$Res>  {
  factory $PushStateCopyWith(PushState value, $Res Function(PushState) _then) = _$PushStateCopyWithImpl;
@useResult
$Res call({
 bool isWeb, bool isIos, bool isStandalone, bool isSupported, bool? serverEnabled, WebPushPermission permission, bool isRegistered, bool isDisabledByUser
});




}
/// @nodoc
class _$PushStateCopyWithImpl<$Res>
    implements $PushStateCopyWith<$Res> {
  _$PushStateCopyWithImpl(this._self, this._then);

  final PushState _self;
  final $Res Function(PushState) _then;

/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isWeb = null,Object? isIos = null,Object? isStandalone = null,Object? isSupported = null,Object? serverEnabled = freezed,Object? permission = null,Object? isRegistered = null,Object? isDisabledByUser = null,}) {
  return _then(_self.copyWith(
isWeb: null == isWeb ? _self.isWeb : isWeb // ignore: cast_nullable_to_non_nullable
as bool,isIos: null == isIos ? _self.isIos : isIos // ignore: cast_nullable_to_non_nullable
as bool,isStandalone: null == isStandalone ? _self.isStandalone : isStandalone // ignore: cast_nullable_to_non_nullable
as bool,isSupported: null == isSupported ? _self.isSupported : isSupported // ignore: cast_nullable_to_non_nullable
as bool,serverEnabled: freezed == serverEnabled ? _self.serverEnabled : serverEnabled // ignore: cast_nullable_to_non_nullable
as bool?,permission: null == permission ? _self.permission : permission // ignore: cast_nullable_to_non_nullable
as WebPushPermission,isRegistered: null == isRegistered ? _self.isRegistered : isRegistered // ignore: cast_nullable_to_non_nullable
as bool,isDisabledByUser: null == isDisabledByUser ? _self.isDisabledByUser : isDisabledByUser // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PushState].
extension PushStatePatterns on PushState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PushState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PushState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PushState value)  $default,){
final _that = this;
switch (_that) {
case _PushState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PushState value)?  $default,){
final _that = this;
switch (_that) {
case _PushState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isWeb,  bool isIos,  bool isStandalone,  bool isSupported,  bool? serverEnabled,  WebPushPermission permission,  bool isRegistered,  bool isDisabledByUser)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PushState() when $default != null:
return $default(_that.isWeb,_that.isIos,_that.isStandalone,_that.isSupported,_that.serverEnabled,_that.permission,_that.isRegistered,_that.isDisabledByUser);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isWeb,  bool isIos,  bool isStandalone,  bool isSupported,  bool? serverEnabled,  WebPushPermission permission,  bool isRegistered,  bool isDisabledByUser)  $default,) {final _that = this;
switch (_that) {
case _PushState():
return $default(_that.isWeb,_that.isIos,_that.isStandalone,_that.isSupported,_that.serverEnabled,_that.permission,_that.isRegistered,_that.isDisabledByUser);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isWeb,  bool isIos,  bool isStandalone,  bool isSupported,  bool? serverEnabled,  WebPushPermission permission,  bool isRegistered,  bool isDisabledByUser)?  $default,) {final _that = this;
switch (_that) {
case _PushState() when $default != null:
return $default(_that.isWeb,_that.isIos,_that.isStandalone,_that.isSupported,_that.serverEnabled,_that.permission,_that.isRegistered,_that.isDisabledByUser);case _:
  return null;

}
}

}

/// @nodoc


class _PushState extends PushState {
  const _PushState({this.isWeb = false, this.isIos = false, this.isStandalone = false, this.isSupported = false, this.serverEnabled, this.permission = WebPushPermission.unsupported, this.isRegistered = false, this.isDisabledByUser = false}): super._();
  

/// Web-сборка. На native вся фича выключена.
@override@JsonKey() final  bool isWeb;
/// iPhone/iPad.
@override@JsonKey() final  bool isIos;
/// Запущено как установленное PWA.
@override@JsonKey() final  bool isStandalone;
/// Браузер поддерживает web push через FCM.
@override@JsonKey() final  bool isSupported;
/// Push включён на сервере (`GET /push/config`). `null` — неизвестно:
/// нет входа или конфиг не загрузился; тогда плашки и переключателя нет.
@override final  bool? serverEnabled;
@override@JsonKey() final  WebPushPermission permission;
/// Устройство зарегистрировано на сервере за текущим пользователем.
@override@JsonKey() final  bool isRegistered;
/// Пользователь выключил push на этом устройстве.
@override@JsonKey() final  bool isDisabledByUser;

/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PushStateCopyWith<_PushState> get copyWith => __$PushStateCopyWithImpl<_PushState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PushState&&(identical(other.isWeb, isWeb) || other.isWeb == isWeb)&&(identical(other.isIos, isIos) || other.isIos == isIos)&&(identical(other.isStandalone, isStandalone) || other.isStandalone == isStandalone)&&(identical(other.isSupported, isSupported) || other.isSupported == isSupported)&&(identical(other.serverEnabled, serverEnabled) || other.serverEnabled == serverEnabled)&&(identical(other.permission, permission) || other.permission == permission)&&(identical(other.isRegistered, isRegistered) || other.isRegistered == isRegistered)&&(identical(other.isDisabledByUser, isDisabledByUser) || other.isDisabledByUser == isDisabledByUser));
}


@override
int get hashCode => Object.hash(runtimeType,isWeb,isIos,isStandalone,isSupported,serverEnabled,permission,isRegistered,isDisabledByUser);

@override
String toString() {
  return 'PushState(isWeb: $isWeb, isIos: $isIos, isStandalone: $isStandalone, isSupported: $isSupported, serverEnabled: $serverEnabled, permission: $permission, isRegistered: $isRegistered, isDisabledByUser: $isDisabledByUser)';
}


}

/// @nodoc
abstract mixin class _$PushStateCopyWith<$Res> implements $PushStateCopyWith<$Res> {
  factory _$PushStateCopyWith(_PushState value, $Res Function(_PushState) _then) = __$PushStateCopyWithImpl;
@override @useResult
$Res call({
 bool isWeb, bool isIos, bool isStandalone, bool isSupported, bool? serverEnabled, WebPushPermission permission, bool isRegistered, bool isDisabledByUser
});




}
/// @nodoc
class __$PushStateCopyWithImpl<$Res>
    implements _$PushStateCopyWith<$Res> {
  __$PushStateCopyWithImpl(this._self, this._then);

  final _PushState _self;
  final $Res Function(_PushState) _then;

/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isWeb = null,Object? isIos = null,Object? isStandalone = null,Object? isSupported = null,Object? serverEnabled = freezed,Object? permission = null,Object? isRegistered = null,Object? isDisabledByUser = null,}) {
  return _then(_PushState(
isWeb: null == isWeb ? _self.isWeb : isWeb // ignore: cast_nullable_to_non_nullable
as bool,isIos: null == isIos ? _self.isIos : isIos // ignore: cast_nullable_to_non_nullable
as bool,isStandalone: null == isStandalone ? _self.isStandalone : isStandalone // ignore: cast_nullable_to_non_nullable
as bool,isSupported: null == isSupported ? _self.isSupported : isSupported // ignore: cast_nullable_to_non_nullable
as bool,serverEnabled: freezed == serverEnabled ? _self.serverEnabled : serverEnabled // ignore: cast_nullable_to_non_nullable
as bool?,permission: null == permission ? _self.permission : permission // ignore: cast_nullable_to_non_nullable
as WebPushPermission,isRegistered: null == isRegistered ? _self.isRegistered : isRegistered // ignore: cast_nullable_to_non_nullable
as bool,isDisabledByUser: null == isDisabledByUser ? _self.isDisabledByUser : isDisabledByUser // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
