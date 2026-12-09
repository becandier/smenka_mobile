// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'push_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PushConfig {

/// У сервера есть учётные данные Firebase и VAPID-ключ.
 bool get enabled;/// Публичный VAPID-ключ для `getToken` в браузере.
 String? get webVapidKey;
/// Create a copy of PushConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushConfigCopyWith<PushConfig> get copyWith => _$PushConfigCopyWithImpl<PushConfig>(this as PushConfig, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushConfig&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.webVapidKey, webVapidKey) || other.webVapidKey == webVapidKey));
}


@override
int get hashCode => Object.hash(runtimeType,enabled,webVapidKey);

@override
String toString() {
  return 'PushConfig(enabled: $enabled, webVapidKey: $webVapidKey)';
}


}

/// @nodoc
abstract mixin class $PushConfigCopyWith<$Res>  {
  factory $PushConfigCopyWith(PushConfig value, $Res Function(PushConfig) _then) = _$PushConfigCopyWithImpl;
@useResult
$Res call({
 bool enabled, String? webVapidKey
});




}
/// @nodoc
class _$PushConfigCopyWithImpl<$Res>
    implements $PushConfigCopyWith<$Res> {
  _$PushConfigCopyWithImpl(this._self, this._then);

  final PushConfig _self;
  final $Res Function(PushConfig) _then;

/// Create a copy of PushConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = null,Object? webVapidKey = freezed,}) {
  return _then(_self.copyWith(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,webVapidKey: freezed == webVapidKey ? _self.webVapidKey : webVapidKey // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PushConfig].
extension PushConfigPatterns on PushConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PushConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PushConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PushConfig value)  $default,){
final _that = this;
switch (_that) {
case _PushConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PushConfig value)?  $default,){
final _that = this;
switch (_that) {
case _PushConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool enabled,  String? webVapidKey)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PushConfig() when $default != null:
return $default(_that.enabled,_that.webVapidKey);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool enabled,  String? webVapidKey)  $default,) {final _that = this;
switch (_that) {
case _PushConfig():
return $default(_that.enabled,_that.webVapidKey);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool enabled,  String? webVapidKey)?  $default,) {final _that = this;
switch (_that) {
case _PushConfig() when $default != null:
return $default(_that.enabled,_that.webVapidKey);case _:
  return null;

}
}

}

/// @nodoc


class _PushConfig extends PushConfig {
  const _PushConfig({required this.enabled, this.webVapidKey}): super._();
  

/// У сервера есть учётные данные Firebase и VAPID-ключ.
@override final  bool enabled;
/// Публичный VAPID-ключ для `getToken` в браузере.
@override final  String? webVapidKey;

/// Create a copy of PushConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PushConfigCopyWith<_PushConfig> get copyWith => __$PushConfigCopyWithImpl<_PushConfig>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PushConfig&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.webVapidKey, webVapidKey) || other.webVapidKey == webVapidKey));
}


@override
int get hashCode => Object.hash(runtimeType,enabled,webVapidKey);

@override
String toString() {
  return 'PushConfig(enabled: $enabled, webVapidKey: $webVapidKey)';
}


}

/// @nodoc
abstract mixin class _$PushConfigCopyWith<$Res> implements $PushConfigCopyWith<$Res> {
  factory _$PushConfigCopyWith(_PushConfig value, $Res Function(_PushConfig) _then) = __$PushConfigCopyWithImpl;
@override @useResult
$Res call({
 bool enabled, String? webVapidKey
});




}
/// @nodoc
class __$PushConfigCopyWithImpl<$Res>
    implements _$PushConfigCopyWith<$Res> {
  __$PushConfigCopyWithImpl(this._self, this._then);

  final _PushConfig _self;
  final $Res Function(_PushConfig) _then;

/// Create a copy of PushConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enabled = null,Object? webVapidKey = freezed,}) {
  return _then(_PushConfig(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,webVapidKey: freezed == webVapidKey ? _self.webVapidKey : webVapidKey // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
