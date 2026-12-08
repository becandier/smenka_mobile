// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'push_config_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PushConfigDto {

 bool get enabled; String? get webVapidKey;
/// Create a copy of PushConfigDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushConfigDtoCopyWith<PushConfigDto> get copyWith => _$PushConfigDtoCopyWithImpl<PushConfigDto>(this as PushConfigDto, _$identity);

  /// Serializes this PushConfigDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushConfigDto&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.webVapidKey, webVapidKey) || other.webVapidKey == webVapidKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,enabled,webVapidKey);

@override
String toString() {
  return 'PushConfigDto(enabled: $enabled, webVapidKey: $webVapidKey)';
}


}

/// @nodoc
abstract mixin class $PushConfigDtoCopyWith<$Res>  {
  factory $PushConfigDtoCopyWith(PushConfigDto value, $Res Function(PushConfigDto) _then) = _$PushConfigDtoCopyWithImpl;
@useResult
$Res call({
 bool enabled, String? webVapidKey
});




}
/// @nodoc
class _$PushConfigDtoCopyWithImpl<$Res>
    implements $PushConfigDtoCopyWith<$Res> {
  _$PushConfigDtoCopyWithImpl(this._self, this._then);

  final PushConfigDto _self;
  final $Res Function(PushConfigDto) _then;

/// Create a copy of PushConfigDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enabled = null,Object? webVapidKey = freezed,}) {
  return _then(_self.copyWith(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,webVapidKey: freezed == webVapidKey ? _self.webVapidKey : webVapidKey // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PushConfigDto].
extension PushConfigDtoPatterns on PushConfigDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PushConfigDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PushConfigDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PushConfigDto value)  $default,){
final _that = this;
switch (_that) {
case _PushConfigDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PushConfigDto value)?  $default,){
final _that = this;
switch (_that) {
case _PushConfigDto() when $default != null:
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
case _PushConfigDto() when $default != null:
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
case _PushConfigDto():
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
case _PushConfigDto() when $default != null:
return $default(_that.enabled,_that.webVapidKey);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PushConfigDto implements PushConfigDto {
  const _PushConfigDto({required this.enabled, this.webVapidKey});
  factory _PushConfigDto.fromJson(Map<String, dynamic> json) => _$PushConfigDtoFromJson(json);

@override final  bool enabled;
@override final  String? webVapidKey;

/// Create a copy of PushConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PushConfigDtoCopyWith<_PushConfigDto> get copyWith => __$PushConfigDtoCopyWithImpl<_PushConfigDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PushConfigDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PushConfigDto&&(identical(other.enabled, enabled) || other.enabled == enabled)&&(identical(other.webVapidKey, webVapidKey) || other.webVapidKey == webVapidKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,enabled,webVapidKey);

@override
String toString() {
  return 'PushConfigDto(enabled: $enabled, webVapidKey: $webVapidKey)';
}


}

/// @nodoc
abstract mixin class _$PushConfigDtoCopyWith<$Res> implements $PushConfigDtoCopyWith<$Res> {
  factory _$PushConfigDtoCopyWith(_PushConfigDto value, $Res Function(_PushConfigDto) _then) = __$PushConfigDtoCopyWithImpl;
@override @useResult
$Res call({
 bool enabled, String? webVapidKey
});




}
/// @nodoc
class __$PushConfigDtoCopyWithImpl<$Res>
    implements _$PushConfigDtoCopyWith<$Res> {
  __$PushConfigDtoCopyWithImpl(this._self, this._then);

  final _PushConfigDto _self;
  final $Res Function(_PushConfigDto) _then;

/// Create a copy of PushConfigDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enabled = null,Object? webVapidKey = freezed,}) {
  return _then(_PushConfigDto(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,webVapidKey: freezed == webVapidKey ? _self.webVapidKey : webVapidKey // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
