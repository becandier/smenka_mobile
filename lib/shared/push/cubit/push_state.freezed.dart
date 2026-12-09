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
 bool get isDisabledByUser;/// Плашку скрыли «Не сейчас» меньше 7 дней назад.
 bool get isBannerSnoozed;/// Идёт включение или выключение по действию пользователя.
 bool get isBusy;/// Нажатие на push, которое ещё не открыто: шелл откроет его, как только
/// пользователь окажется в авторизованной зоне.
 PushOpenRequest? get pendingOpen;
/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushStateCopyWith<PushState> get copyWith => _$PushStateCopyWithImpl<PushState>(this as PushState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushState&&(identical(other.isWeb, isWeb) || other.isWeb == isWeb)&&(identical(other.isIos, isIos) || other.isIos == isIos)&&(identical(other.isStandalone, isStandalone) || other.isStandalone == isStandalone)&&(identical(other.isSupported, isSupported) || other.isSupported == isSupported)&&(identical(other.serverEnabled, serverEnabled) || other.serverEnabled == serverEnabled)&&(identical(other.permission, permission) || other.permission == permission)&&(identical(other.isRegistered, isRegistered) || other.isRegistered == isRegistered)&&(identical(other.isDisabledByUser, isDisabledByUser) || other.isDisabledByUser == isDisabledByUser)&&(identical(other.isBannerSnoozed, isBannerSnoozed) || other.isBannerSnoozed == isBannerSnoozed)&&(identical(other.isBusy, isBusy) || other.isBusy == isBusy)&&(identical(other.pendingOpen, pendingOpen) || other.pendingOpen == pendingOpen));
}


@override
int get hashCode => Object.hash(runtimeType,isWeb,isIos,isStandalone,isSupported,serverEnabled,permission,isRegistered,isDisabledByUser,isBannerSnoozed,isBusy,pendingOpen);

@override
String toString() {
  return 'PushState(isWeb: $isWeb, isIos: $isIos, isStandalone: $isStandalone, isSupported: $isSupported, serverEnabled: $serverEnabled, permission: $permission, isRegistered: $isRegistered, isDisabledByUser: $isDisabledByUser, isBannerSnoozed: $isBannerSnoozed, isBusy: $isBusy, pendingOpen: $pendingOpen)';
}


}

/// @nodoc
abstract mixin class $PushStateCopyWith<$Res>  {
  factory $PushStateCopyWith(PushState value, $Res Function(PushState) _then) = _$PushStateCopyWithImpl;
@useResult
$Res call({
 bool isWeb, bool isIos, bool isStandalone, bool isSupported, bool? serverEnabled, WebPushPermission permission, bool isRegistered, bool isDisabledByUser, bool isBannerSnoozed, bool isBusy, PushOpenRequest? pendingOpen
});


$PushOpenRequestCopyWith<$Res>? get pendingOpen;

}
/// @nodoc
class _$PushStateCopyWithImpl<$Res>
    implements $PushStateCopyWith<$Res> {
  _$PushStateCopyWithImpl(this._self, this._then);

  final PushState _self;
  final $Res Function(PushState) _then;

/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isWeb = null,Object? isIos = null,Object? isStandalone = null,Object? isSupported = null,Object? serverEnabled = freezed,Object? permission = null,Object? isRegistered = null,Object? isDisabledByUser = null,Object? isBannerSnoozed = null,Object? isBusy = null,Object? pendingOpen = freezed,}) {
  return _then(_self.copyWith(
isWeb: null == isWeb ? _self.isWeb : isWeb // ignore: cast_nullable_to_non_nullable
as bool,isIos: null == isIos ? _self.isIos : isIos // ignore: cast_nullable_to_non_nullable
as bool,isStandalone: null == isStandalone ? _self.isStandalone : isStandalone // ignore: cast_nullable_to_non_nullable
as bool,isSupported: null == isSupported ? _self.isSupported : isSupported // ignore: cast_nullable_to_non_nullable
as bool,serverEnabled: freezed == serverEnabled ? _self.serverEnabled : serverEnabled // ignore: cast_nullable_to_non_nullable
as bool?,permission: null == permission ? _self.permission : permission // ignore: cast_nullable_to_non_nullable
as WebPushPermission,isRegistered: null == isRegistered ? _self.isRegistered : isRegistered // ignore: cast_nullable_to_non_nullable
as bool,isDisabledByUser: null == isDisabledByUser ? _self.isDisabledByUser : isDisabledByUser // ignore: cast_nullable_to_non_nullable
as bool,isBannerSnoozed: null == isBannerSnoozed ? _self.isBannerSnoozed : isBannerSnoozed // ignore: cast_nullable_to_non_nullable
as bool,isBusy: null == isBusy ? _self.isBusy : isBusy // ignore: cast_nullable_to_non_nullable
as bool,pendingOpen: freezed == pendingOpen ? _self.pendingOpen : pendingOpen // ignore: cast_nullable_to_non_nullable
as PushOpenRequest?,
  ));
}
/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PushOpenRequestCopyWith<$Res>? get pendingOpen {
    if (_self.pendingOpen == null) {
    return null;
  }

  return $PushOpenRequestCopyWith<$Res>(_self.pendingOpen!, (value) {
    return _then(_self.copyWith(pendingOpen: value));
  });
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isWeb,  bool isIos,  bool isStandalone,  bool isSupported,  bool? serverEnabled,  WebPushPermission permission,  bool isRegistered,  bool isDisabledByUser,  bool isBannerSnoozed,  bool isBusy,  PushOpenRequest? pendingOpen)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PushState() when $default != null:
return $default(_that.isWeb,_that.isIos,_that.isStandalone,_that.isSupported,_that.serverEnabled,_that.permission,_that.isRegistered,_that.isDisabledByUser,_that.isBannerSnoozed,_that.isBusy,_that.pendingOpen);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isWeb,  bool isIos,  bool isStandalone,  bool isSupported,  bool? serverEnabled,  WebPushPermission permission,  bool isRegistered,  bool isDisabledByUser,  bool isBannerSnoozed,  bool isBusy,  PushOpenRequest? pendingOpen)  $default,) {final _that = this;
switch (_that) {
case _PushState():
return $default(_that.isWeb,_that.isIos,_that.isStandalone,_that.isSupported,_that.serverEnabled,_that.permission,_that.isRegistered,_that.isDisabledByUser,_that.isBannerSnoozed,_that.isBusy,_that.pendingOpen);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isWeb,  bool isIos,  bool isStandalone,  bool isSupported,  bool? serverEnabled,  WebPushPermission permission,  bool isRegistered,  bool isDisabledByUser,  bool isBannerSnoozed,  bool isBusy,  PushOpenRequest? pendingOpen)?  $default,) {final _that = this;
switch (_that) {
case _PushState() when $default != null:
return $default(_that.isWeb,_that.isIos,_that.isStandalone,_that.isSupported,_that.serverEnabled,_that.permission,_that.isRegistered,_that.isDisabledByUser,_that.isBannerSnoozed,_that.isBusy,_that.pendingOpen);case _:
  return null;

}
}

}

/// @nodoc


class _PushState extends PushState {
  const _PushState({this.isWeb = false, this.isIos = false, this.isStandalone = false, this.isSupported = false, this.serverEnabled, this.permission = WebPushPermission.unsupported, this.isRegistered = false, this.isDisabledByUser = false, this.isBannerSnoozed = false, this.isBusy = false, this.pendingOpen}): super._();
  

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
/// Плашку скрыли «Не сейчас» меньше 7 дней назад.
@override@JsonKey() final  bool isBannerSnoozed;
/// Идёт включение или выключение по действию пользователя.
@override@JsonKey() final  bool isBusy;
/// Нажатие на push, которое ещё не открыто: шелл откроет его, как только
/// пользователь окажется в авторизованной зоне.
@override final  PushOpenRequest? pendingOpen;

/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PushStateCopyWith<_PushState> get copyWith => __$PushStateCopyWithImpl<_PushState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PushState&&(identical(other.isWeb, isWeb) || other.isWeb == isWeb)&&(identical(other.isIos, isIos) || other.isIos == isIos)&&(identical(other.isStandalone, isStandalone) || other.isStandalone == isStandalone)&&(identical(other.isSupported, isSupported) || other.isSupported == isSupported)&&(identical(other.serverEnabled, serverEnabled) || other.serverEnabled == serverEnabled)&&(identical(other.permission, permission) || other.permission == permission)&&(identical(other.isRegistered, isRegistered) || other.isRegistered == isRegistered)&&(identical(other.isDisabledByUser, isDisabledByUser) || other.isDisabledByUser == isDisabledByUser)&&(identical(other.isBannerSnoozed, isBannerSnoozed) || other.isBannerSnoozed == isBannerSnoozed)&&(identical(other.isBusy, isBusy) || other.isBusy == isBusy)&&(identical(other.pendingOpen, pendingOpen) || other.pendingOpen == pendingOpen));
}


@override
int get hashCode => Object.hash(runtimeType,isWeb,isIos,isStandalone,isSupported,serverEnabled,permission,isRegistered,isDisabledByUser,isBannerSnoozed,isBusy,pendingOpen);

@override
String toString() {
  return 'PushState(isWeb: $isWeb, isIos: $isIos, isStandalone: $isStandalone, isSupported: $isSupported, serverEnabled: $serverEnabled, permission: $permission, isRegistered: $isRegistered, isDisabledByUser: $isDisabledByUser, isBannerSnoozed: $isBannerSnoozed, isBusy: $isBusy, pendingOpen: $pendingOpen)';
}


}

/// @nodoc
abstract mixin class _$PushStateCopyWith<$Res> implements $PushStateCopyWith<$Res> {
  factory _$PushStateCopyWith(_PushState value, $Res Function(_PushState) _then) = __$PushStateCopyWithImpl;
@override @useResult
$Res call({
 bool isWeb, bool isIos, bool isStandalone, bool isSupported, bool? serverEnabled, WebPushPermission permission, bool isRegistered, bool isDisabledByUser, bool isBannerSnoozed, bool isBusy, PushOpenRequest? pendingOpen
});


@override $PushOpenRequestCopyWith<$Res>? get pendingOpen;

}
/// @nodoc
class __$PushStateCopyWithImpl<$Res>
    implements _$PushStateCopyWith<$Res> {
  __$PushStateCopyWithImpl(this._self, this._then);

  final _PushState _self;
  final $Res Function(_PushState) _then;

/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isWeb = null,Object? isIos = null,Object? isStandalone = null,Object? isSupported = null,Object? serverEnabled = freezed,Object? permission = null,Object? isRegistered = null,Object? isDisabledByUser = null,Object? isBannerSnoozed = null,Object? isBusy = null,Object? pendingOpen = freezed,}) {
  return _then(_PushState(
isWeb: null == isWeb ? _self.isWeb : isWeb // ignore: cast_nullable_to_non_nullable
as bool,isIos: null == isIos ? _self.isIos : isIos // ignore: cast_nullable_to_non_nullable
as bool,isStandalone: null == isStandalone ? _self.isStandalone : isStandalone // ignore: cast_nullable_to_non_nullable
as bool,isSupported: null == isSupported ? _self.isSupported : isSupported // ignore: cast_nullable_to_non_nullable
as bool,serverEnabled: freezed == serverEnabled ? _self.serverEnabled : serverEnabled // ignore: cast_nullable_to_non_nullable
as bool?,permission: null == permission ? _self.permission : permission // ignore: cast_nullable_to_non_nullable
as WebPushPermission,isRegistered: null == isRegistered ? _self.isRegistered : isRegistered // ignore: cast_nullable_to_non_nullable
as bool,isDisabledByUser: null == isDisabledByUser ? _self.isDisabledByUser : isDisabledByUser // ignore: cast_nullable_to_non_nullable
as bool,isBannerSnoozed: null == isBannerSnoozed ? _self.isBannerSnoozed : isBannerSnoozed // ignore: cast_nullable_to_non_nullable
as bool,isBusy: null == isBusy ? _self.isBusy : isBusy // ignore: cast_nullable_to_non_nullable
as bool,pendingOpen: freezed == pendingOpen ? _self.pendingOpen : pendingOpen // ignore: cast_nullable_to_non_nullable
as PushOpenRequest?,
  ));
}

/// Create a copy of PushState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PushOpenRequestCopyWith<$Res>? get pendingOpen {
    if (_self.pendingOpen == null) {
    return null;
  }

  return $PushOpenRequestCopyWith<$Res>(_self.pendingOpen!, (value) {
    return _then(_self.copyWith(pendingOpen: value));
  });
}
}

/// @nodoc
mixin _$PushOpenRequest {

 String get notificationId; int get sequence;
/// Create a copy of PushOpenRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PushOpenRequestCopyWith<PushOpenRequest> get copyWith => _$PushOpenRequestCopyWithImpl<PushOpenRequest>(this as PushOpenRequest, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PushOpenRequest&&(identical(other.notificationId, notificationId) || other.notificationId == notificationId)&&(identical(other.sequence, sequence) || other.sequence == sequence));
}


@override
int get hashCode => Object.hash(runtimeType,notificationId,sequence);

@override
String toString() {
  return 'PushOpenRequest(notificationId: $notificationId, sequence: $sequence)';
}


}

/// @nodoc
abstract mixin class $PushOpenRequestCopyWith<$Res>  {
  factory $PushOpenRequestCopyWith(PushOpenRequest value, $Res Function(PushOpenRequest) _then) = _$PushOpenRequestCopyWithImpl;
@useResult
$Res call({
 String notificationId, int sequence
});




}
/// @nodoc
class _$PushOpenRequestCopyWithImpl<$Res>
    implements $PushOpenRequestCopyWith<$Res> {
  _$PushOpenRequestCopyWithImpl(this._self, this._then);

  final PushOpenRequest _self;
  final $Res Function(PushOpenRequest) _then;

/// Create a copy of PushOpenRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? notificationId = null,Object? sequence = null,}) {
  return _then(_self.copyWith(
notificationId: null == notificationId ? _self.notificationId : notificationId // ignore: cast_nullable_to_non_nullable
as String,sequence: null == sequence ? _self.sequence : sequence // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PushOpenRequest].
extension PushOpenRequestPatterns on PushOpenRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PushOpenRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PushOpenRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PushOpenRequest value)  $default,){
final _that = this;
switch (_that) {
case _PushOpenRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PushOpenRequest value)?  $default,){
final _that = this;
switch (_that) {
case _PushOpenRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String notificationId,  int sequence)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PushOpenRequest() when $default != null:
return $default(_that.notificationId,_that.sequence);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String notificationId,  int sequence)  $default,) {final _that = this;
switch (_that) {
case _PushOpenRequest():
return $default(_that.notificationId,_that.sequence);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String notificationId,  int sequence)?  $default,) {final _that = this;
switch (_that) {
case _PushOpenRequest() when $default != null:
return $default(_that.notificationId,_that.sequence);case _:
  return null;

}
}

}

/// @nodoc


class _PushOpenRequest implements PushOpenRequest {
  const _PushOpenRequest({required this.notificationId, required this.sequence});
  

@override final  String notificationId;
@override final  int sequence;

/// Create a copy of PushOpenRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PushOpenRequestCopyWith<_PushOpenRequest> get copyWith => __$PushOpenRequestCopyWithImpl<_PushOpenRequest>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PushOpenRequest&&(identical(other.notificationId, notificationId) || other.notificationId == notificationId)&&(identical(other.sequence, sequence) || other.sequence == sequence));
}


@override
int get hashCode => Object.hash(runtimeType,notificationId,sequence);

@override
String toString() {
  return 'PushOpenRequest(notificationId: $notificationId, sequence: $sequence)';
}


}

/// @nodoc
abstract mixin class _$PushOpenRequestCopyWith<$Res> implements $PushOpenRequestCopyWith<$Res> {
  factory _$PushOpenRequestCopyWith(_PushOpenRequest value, $Res Function(_PushOpenRequest) _then) = __$PushOpenRequestCopyWithImpl;
@override @useResult
$Res call({
 String notificationId, int sequence
});




}
/// @nodoc
class __$PushOpenRequestCopyWithImpl<$Res>
    implements _$PushOpenRequestCopyWith<$Res> {
  __$PushOpenRequestCopyWithImpl(this._self, this._then);

  final _PushOpenRequest _self;
  final $Res Function(_PushOpenRequest) _then;

/// Create a copy of PushOpenRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? notificationId = null,Object? sequence = null,}) {
  return _then(_PushOpenRequest(
notificationId: null == notificationId ? _self.notificationId : notificationId // ignore: cast_nullable_to_non_nullable
as String,sequence: null == sequence ? _self.sequence : sequence // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
