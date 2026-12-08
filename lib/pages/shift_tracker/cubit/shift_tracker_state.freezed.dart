// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'shift_tracker_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ShiftTrackerState {

/// Активная смена (SectionData — loading/error на init, success при наличии)
 SectionData<Shift> get activeShift;/// Организации пользователя
 SectionData<List<Organization>> get organizations;/// Выбранная организация (null = персональная)
 String? get selectedOrganizationId;/// Таймер — обновляется каждую секунду
 int get elapsedSeconds;/// Статус действия (start/pause/resume/finish) — transient
 FeatureStatus get actionStatus; String? get actionError;/// Машинный `error.code` последнего действия (для маппинга сетевых ошибок)
 String? get actionErrorCode;/// Нет сетевого подключения (по данным connectivity_plus)
 bool get isOffline;/// Предупреждение о низкой точности GPS
 bool get showLowAccuracyWarning;/// Отказ геолокации на последней попытке старта — сам объект таксономии
/// `GeoService`, а не только ветка `StartShiftResult`. Нужен UI-слою,
/// чтобы построить диалог по типу отказа и (в `shift_geo_photo_fallback`)
/// передать на бэк фактический `GeoFailure.code`, а не выведенную из
/// enum-ветки строку. `null` — гео-отказа на последней попытке не было.
 GeoFailure? get lastGeoFailure;/// Уровень блокировки для [lastGeoFailure] — результат пост-диагностики
/// (`geo_troubleshooting`). Осмыслен только для
/// `GeoPermissionDeniedForever` на web; в остальных случаях
/// [GeoBlockLevel.unknown].
 GeoBlockLevel get geoBlockLevel;/// Одноразовый нотис: смену авто-завершил бэкенд (поллинг обнаружил, что
/// активной/приостановленной смены больше нет). UI показывает тост и
/// сбрасывает флаг.
 bool get shiftAutoFinished;/// Рабочая точка старта смены. Для организаций без гео-проверки —
/// выбирается сотрудником вручную в модалке (`showWorkLocationSelector`).
/// Для организаций с гео-проверкой — резолвится самим кубитом внутри
/// `ShiftTrackerCubit.startShift` по свежим координатам
/// (`GET .../work-locations/nearby`, `shift_start_location_choice`):
/// автоматически при ровно одной подходящей точке, либо выбором
/// сотрудника в модалке при нескольких. `null` — не выбрана/не
/// резолвлена; при смене организации сбрасывается.
 WorkLocation? get selectedWorkLocation;/// Индикатор «Определяем местоположение…» — идёт только во время самого
/// запроса координат (`shift_start_location_choice`), не всей операции
/// старта. Кнопка блокирована и без него — через [isActionLoading].
 bool get isLocating;/// Ближайшая точка ВНЕ радиуса — заполняется, когда сотрудник не попал ни
/// в одну зону (`nearby.items` пуст) и сервер прислал подсказку.
/// `null` — либо подходящая точка нашлась, либо у организации нет точек
/// за пределами радиуса вовсе (`shift_start_location_choice`).
 NearestOutsideWorkLocation? get nearestOutsideHint;/// Кандидаты для модалки выбора точки — заполняется при `>1` подходящей
/// точке (см. `StartShiftResult.workLocationSelectionRequired`), порядок
/// сервера (по возрастанию расстояния) не пересортировывается. Пусто вне
/// этого сценария.
 List<NearbyWorkLocation> get nearbyWorkLocations;/// Эффективный набор графиков сотрудника для выбранной организации+точки
/// (`work_schedules`). Только для орг-смены — для персональной остаётся
/// в начальном состоянии.
 SectionData<MySchedules> get schedules;/// Выбранный график старта. `null` — не выбран (0 графиков, либо >1 и
/// выбор ещё не сделан).
 String? get selectedWorkScheduleId;/// «Сейчас» на idle-экране — обновляется `ShiftTrackerCubit` раз в
/// секунду, пока показывается организационная смена и графики загружены
/// (тот же принцип, что и тикающий [elapsedSeconds] для активной смены,
/// только для пересчёта стартуемости окна графика, см.
/// `schedule_window_enforcement/mobile.md`). `null`, пока тик не
/// запущен (сеть ещё грузится / смена активна / кубит закрыт).
 DateTime? get idleNow;/// Последняя завершённая своя смена с ещё открытым окном дозаполнения
/// чек-листа (`checklist_grace_period`) — драйвер «заметного блока» на
/// idle-экране (mobile.md, п.2). `null` — смены не было, обязательные
/// пункты уже закрыты, либо окно истекло.
 Shift? get checklistGraceShift;/// Дедлайн окна `checklistGraceShift` — момент из ответа
/// `GET /shifts/{id}/checklists` (`fill_deadline_at`), UTC. `null`
/// вместе с `checklistGraceShift`.
 DateTime? get checklistGraceDeadlineAt;/// Тик обратного отсчёта окна — обновляется раз в секунду, пока окно
/// открыто (`ShiftTrackerCubit._tickChecklistGrace`). Отдельное от
/// `checklistGraceDeadlineAt` поле — чтобы блок пересчитывал остаток
/// каждую секунду без лишних действий над остальным стейтом.
 DateTime? get checklistGraceNow;/// Сервер отклонил старт без организации (409
/// `PERSONAL_SHIFT_NOT_CONFIRMED` — он считает пользователя участником),
/// а после перечитки клиент так и не увидел доступных организаций
/// (shift_personal_guard). Без выхода «Начать» снова получала бы 409:
/// экран показывает ссылку «Начать персональную смену» с модалкой
/// подтверждения, она шлёт `personal_confirmed: true`. Сбрасывается,
/// как только организации загрузились.
 bool get personalConfirmationRequired;
/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ShiftTrackerStateCopyWith<ShiftTrackerState> get copyWith => _$ShiftTrackerStateCopyWithImpl<ShiftTrackerState>(this as ShiftTrackerState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ShiftTrackerState&&(identical(other.activeShift, activeShift) || other.activeShift == activeShift)&&(identical(other.organizations, organizations) || other.organizations == organizations)&&(identical(other.selectedOrganizationId, selectedOrganizationId) || other.selectedOrganizationId == selectedOrganizationId)&&(identical(other.elapsedSeconds, elapsedSeconds) || other.elapsedSeconds == elapsedSeconds)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionError, actionError) || other.actionError == actionError)&&(identical(other.actionErrorCode, actionErrorCode) || other.actionErrorCode == actionErrorCode)&&(identical(other.isOffline, isOffline) || other.isOffline == isOffline)&&(identical(other.showLowAccuracyWarning, showLowAccuracyWarning) || other.showLowAccuracyWarning == showLowAccuracyWarning)&&(identical(other.lastGeoFailure, lastGeoFailure) || other.lastGeoFailure == lastGeoFailure)&&(identical(other.geoBlockLevel, geoBlockLevel) || other.geoBlockLevel == geoBlockLevel)&&(identical(other.shiftAutoFinished, shiftAutoFinished) || other.shiftAutoFinished == shiftAutoFinished)&&(identical(other.selectedWorkLocation, selectedWorkLocation) || other.selectedWorkLocation == selectedWorkLocation)&&(identical(other.isLocating, isLocating) || other.isLocating == isLocating)&&(identical(other.nearestOutsideHint, nearestOutsideHint) || other.nearestOutsideHint == nearestOutsideHint)&&const DeepCollectionEquality().equals(other.nearbyWorkLocations, nearbyWorkLocations)&&(identical(other.schedules, schedules) || other.schedules == schedules)&&(identical(other.selectedWorkScheduleId, selectedWorkScheduleId) || other.selectedWorkScheduleId == selectedWorkScheduleId)&&(identical(other.idleNow, idleNow) || other.idleNow == idleNow)&&(identical(other.checklistGraceShift, checklistGraceShift) || other.checklistGraceShift == checklistGraceShift)&&(identical(other.checklistGraceDeadlineAt, checklistGraceDeadlineAt) || other.checklistGraceDeadlineAt == checklistGraceDeadlineAt)&&(identical(other.checklistGraceNow, checklistGraceNow) || other.checklistGraceNow == checklistGraceNow)&&(identical(other.personalConfirmationRequired, personalConfirmationRequired) || other.personalConfirmationRequired == personalConfirmationRequired));
}


@override
int get hashCode => Object.hashAll([runtimeType,activeShift,organizations,selectedOrganizationId,elapsedSeconds,actionStatus,actionError,actionErrorCode,isOffline,showLowAccuracyWarning,lastGeoFailure,geoBlockLevel,shiftAutoFinished,selectedWorkLocation,isLocating,nearestOutsideHint,const DeepCollectionEquality().hash(nearbyWorkLocations),schedules,selectedWorkScheduleId,idleNow,checklistGraceShift,checklistGraceDeadlineAt,checklistGraceNow,personalConfirmationRequired]);

@override
String toString() {
  return 'ShiftTrackerState(activeShift: $activeShift, organizations: $organizations, selectedOrganizationId: $selectedOrganizationId, elapsedSeconds: $elapsedSeconds, actionStatus: $actionStatus, actionError: $actionError, actionErrorCode: $actionErrorCode, isOffline: $isOffline, showLowAccuracyWarning: $showLowAccuracyWarning, lastGeoFailure: $lastGeoFailure, geoBlockLevel: $geoBlockLevel, shiftAutoFinished: $shiftAutoFinished, selectedWorkLocation: $selectedWorkLocation, isLocating: $isLocating, nearestOutsideHint: $nearestOutsideHint, nearbyWorkLocations: $nearbyWorkLocations, schedules: $schedules, selectedWorkScheduleId: $selectedWorkScheduleId, idleNow: $idleNow, checklistGraceShift: $checklistGraceShift, checklistGraceDeadlineAt: $checklistGraceDeadlineAt, checklistGraceNow: $checklistGraceNow, personalConfirmationRequired: $personalConfirmationRequired)';
}


}

/// @nodoc
abstract mixin class $ShiftTrackerStateCopyWith<$Res>  {
  factory $ShiftTrackerStateCopyWith(ShiftTrackerState value, $Res Function(ShiftTrackerState) _then) = _$ShiftTrackerStateCopyWithImpl;
@useResult
$Res call({
 SectionData<Shift> activeShift, SectionData<List<Organization>> organizations, String? selectedOrganizationId, int elapsedSeconds, FeatureStatus actionStatus, String? actionError, String? actionErrorCode, bool isOffline, bool showLowAccuracyWarning, GeoFailure? lastGeoFailure, GeoBlockLevel geoBlockLevel, bool shiftAutoFinished, WorkLocation? selectedWorkLocation, bool isLocating, NearestOutsideWorkLocation? nearestOutsideHint, List<NearbyWorkLocation> nearbyWorkLocations, SectionData<MySchedules> schedules, String? selectedWorkScheduleId, DateTime? idleNow, Shift? checklistGraceShift, DateTime? checklistGraceDeadlineAt, DateTime? checklistGraceNow, bool personalConfirmationRequired
});


$SectionDataCopyWith<Shift, $Res> get activeShift;$SectionDataCopyWith<List<Organization>, $Res> get organizations;$WorkLocationCopyWith<$Res>? get selectedWorkLocation;$NearestOutsideWorkLocationCopyWith<$Res>? get nearestOutsideHint;$SectionDataCopyWith<MySchedules, $Res> get schedules;$ShiftCopyWith<$Res>? get checklistGraceShift;

}
/// @nodoc
class _$ShiftTrackerStateCopyWithImpl<$Res>
    implements $ShiftTrackerStateCopyWith<$Res> {
  _$ShiftTrackerStateCopyWithImpl(this._self, this._then);

  final ShiftTrackerState _self;
  final $Res Function(ShiftTrackerState) _then;

/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activeShift = null,Object? organizations = null,Object? selectedOrganizationId = freezed,Object? elapsedSeconds = null,Object? actionStatus = null,Object? actionError = freezed,Object? actionErrorCode = freezed,Object? isOffline = null,Object? showLowAccuracyWarning = null,Object? lastGeoFailure = freezed,Object? geoBlockLevel = null,Object? shiftAutoFinished = null,Object? selectedWorkLocation = freezed,Object? isLocating = null,Object? nearestOutsideHint = freezed,Object? nearbyWorkLocations = null,Object? schedules = null,Object? selectedWorkScheduleId = freezed,Object? idleNow = freezed,Object? checklistGraceShift = freezed,Object? checklistGraceDeadlineAt = freezed,Object? checklistGraceNow = freezed,Object? personalConfirmationRequired = null,}) {
  return _then(_self.copyWith(
activeShift: null == activeShift ? _self.activeShift : activeShift // ignore: cast_nullable_to_non_nullable
as SectionData<Shift>,organizations: null == organizations ? _self.organizations : organizations // ignore: cast_nullable_to_non_nullable
as SectionData<List<Organization>>,selectedOrganizationId: freezed == selectedOrganizationId ? _self.selectedOrganizationId : selectedOrganizationId // ignore: cast_nullable_to_non_nullable
as String?,elapsedSeconds: null == elapsedSeconds ? _self.elapsedSeconds : elapsedSeconds // ignore: cast_nullable_to_non_nullable
as int,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as FeatureStatus,actionError: freezed == actionError ? _self.actionError : actionError // ignore: cast_nullable_to_non_nullable
as String?,actionErrorCode: freezed == actionErrorCode ? _self.actionErrorCode : actionErrorCode // ignore: cast_nullable_to_non_nullable
as String?,isOffline: null == isOffline ? _self.isOffline : isOffline // ignore: cast_nullable_to_non_nullable
as bool,showLowAccuracyWarning: null == showLowAccuracyWarning ? _self.showLowAccuracyWarning : showLowAccuracyWarning // ignore: cast_nullable_to_non_nullable
as bool,lastGeoFailure: freezed == lastGeoFailure ? _self.lastGeoFailure : lastGeoFailure // ignore: cast_nullable_to_non_nullable
as GeoFailure?,geoBlockLevel: null == geoBlockLevel ? _self.geoBlockLevel : geoBlockLevel // ignore: cast_nullable_to_non_nullable
as GeoBlockLevel,shiftAutoFinished: null == shiftAutoFinished ? _self.shiftAutoFinished : shiftAutoFinished // ignore: cast_nullable_to_non_nullable
as bool,selectedWorkLocation: freezed == selectedWorkLocation ? _self.selectedWorkLocation : selectedWorkLocation // ignore: cast_nullable_to_non_nullable
as WorkLocation?,isLocating: null == isLocating ? _self.isLocating : isLocating // ignore: cast_nullable_to_non_nullable
as bool,nearestOutsideHint: freezed == nearestOutsideHint ? _self.nearestOutsideHint : nearestOutsideHint // ignore: cast_nullable_to_non_nullable
as NearestOutsideWorkLocation?,nearbyWorkLocations: null == nearbyWorkLocations ? _self.nearbyWorkLocations : nearbyWorkLocations // ignore: cast_nullable_to_non_nullable
as List<NearbyWorkLocation>,schedules: null == schedules ? _self.schedules : schedules // ignore: cast_nullable_to_non_nullable
as SectionData<MySchedules>,selectedWorkScheduleId: freezed == selectedWorkScheduleId ? _self.selectedWorkScheduleId : selectedWorkScheduleId // ignore: cast_nullable_to_non_nullable
as String?,idleNow: freezed == idleNow ? _self.idleNow : idleNow // ignore: cast_nullable_to_non_nullable
as DateTime?,checklistGraceShift: freezed == checklistGraceShift ? _self.checklistGraceShift : checklistGraceShift // ignore: cast_nullable_to_non_nullable
as Shift?,checklistGraceDeadlineAt: freezed == checklistGraceDeadlineAt ? _self.checklistGraceDeadlineAt : checklistGraceDeadlineAt // ignore: cast_nullable_to_non_nullable
as DateTime?,checklistGraceNow: freezed == checklistGraceNow ? _self.checklistGraceNow : checklistGraceNow // ignore: cast_nullable_to_non_nullable
as DateTime?,personalConfirmationRequired: null == personalConfirmationRequired ? _self.personalConfirmationRequired : personalConfirmationRequired // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SectionDataCopyWith<Shift, $Res> get activeShift {
  
  return $SectionDataCopyWith<Shift, $Res>(_self.activeShift, (value) {
    return _then(_self.copyWith(activeShift: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SectionDataCopyWith<List<Organization>, $Res> get organizations {
  
  return $SectionDataCopyWith<List<Organization>, $Res>(_self.organizations, (value) {
    return _then(_self.copyWith(organizations: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkLocationCopyWith<$Res>? get selectedWorkLocation {
    if (_self.selectedWorkLocation == null) {
    return null;
  }

  return $WorkLocationCopyWith<$Res>(_self.selectedWorkLocation!, (value) {
    return _then(_self.copyWith(selectedWorkLocation: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NearestOutsideWorkLocationCopyWith<$Res>? get nearestOutsideHint {
    if (_self.nearestOutsideHint == null) {
    return null;
  }

  return $NearestOutsideWorkLocationCopyWith<$Res>(_self.nearestOutsideHint!, (value) {
    return _then(_self.copyWith(nearestOutsideHint: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SectionDataCopyWith<MySchedules, $Res> get schedules {
  
  return $SectionDataCopyWith<MySchedules, $Res>(_self.schedules, (value) {
    return _then(_self.copyWith(schedules: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ShiftCopyWith<$Res>? get checklistGraceShift {
    if (_self.checklistGraceShift == null) {
    return null;
  }

  return $ShiftCopyWith<$Res>(_self.checklistGraceShift!, (value) {
    return _then(_self.copyWith(checklistGraceShift: value));
  });
}
}


/// Adds pattern-matching-related methods to [ShiftTrackerState].
extension ShiftTrackerStatePatterns on ShiftTrackerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ShiftTrackerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ShiftTrackerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ShiftTrackerState value)  $default,){
final _that = this;
switch (_that) {
case _ShiftTrackerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ShiftTrackerState value)?  $default,){
final _that = this;
switch (_that) {
case _ShiftTrackerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SectionData<Shift> activeShift,  SectionData<List<Organization>> organizations,  String? selectedOrganizationId,  int elapsedSeconds,  FeatureStatus actionStatus,  String? actionError,  String? actionErrorCode,  bool isOffline,  bool showLowAccuracyWarning,  GeoFailure? lastGeoFailure,  GeoBlockLevel geoBlockLevel,  bool shiftAutoFinished,  WorkLocation? selectedWorkLocation,  bool isLocating,  NearestOutsideWorkLocation? nearestOutsideHint,  List<NearbyWorkLocation> nearbyWorkLocations,  SectionData<MySchedules> schedules,  String? selectedWorkScheduleId,  DateTime? idleNow,  Shift? checklistGraceShift,  DateTime? checklistGraceDeadlineAt,  DateTime? checklistGraceNow,  bool personalConfirmationRequired)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ShiftTrackerState() when $default != null:
return $default(_that.activeShift,_that.organizations,_that.selectedOrganizationId,_that.elapsedSeconds,_that.actionStatus,_that.actionError,_that.actionErrorCode,_that.isOffline,_that.showLowAccuracyWarning,_that.lastGeoFailure,_that.geoBlockLevel,_that.shiftAutoFinished,_that.selectedWorkLocation,_that.isLocating,_that.nearestOutsideHint,_that.nearbyWorkLocations,_that.schedules,_that.selectedWorkScheduleId,_that.idleNow,_that.checklistGraceShift,_that.checklistGraceDeadlineAt,_that.checklistGraceNow,_that.personalConfirmationRequired);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SectionData<Shift> activeShift,  SectionData<List<Organization>> organizations,  String? selectedOrganizationId,  int elapsedSeconds,  FeatureStatus actionStatus,  String? actionError,  String? actionErrorCode,  bool isOffline,  bool showLowAccuracyWarning,  GeoFailure? lastGeoFailure,  GeoBlockLevel geoBlockLevel,  bool shiftAutoFinished,  WorkLocation? selectedWorkLocation,  bool isLocating,  NearestOutsideWorkLocation? nearestOutsideHint,  List<NearbyWorkLocation> nearbyWorkLocations,  SectionData<MySchedules> schedules,  String? selectedWorkScheduleId,  DateTime? idleNow,  Shift? checklistGraceShift,  DateTime? checklistGraceDeadlineAt,  DateTime? checklistGraceNow,  bool personalConfirmationRequired)  $default,) {final _that = this;
switch (_that) {
case _ShiftTrackerState():
return $default(_that.activeShift,_that.organizations,_that.selectedOrganizationId,_that.elapsedSeconds,_that.actionStatus,_that.actionError,_that.actionErrorCode,_that.isOffline,_that.showLowAccuracyWarning,_that.lastGeoFailure,_that.geoBlockLevel,_that.shiftAutoFinished,_that.selectedWorkLocation,_that.isLocating,_that.nearestOutsideHint,_that.nearbyWorkLocations,_that.schedules,_that.selectedWorkScheduleId,_that.idleNow,_that.checklistGraceShift,_that.checklistGraceDeadlineAt,_that.checklistGraceNow,_that.personalConfirmationRequired);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SectionData<Shift> activeShift,  SectionData<List<Organization>> organizations,  String? selectedOrganizationId,  int elapsedSeconds,  FeatureStatus actionStatus,  String? actionError,  String? actionErrorCode,  bool isOffline,  bool showLowAccuracyWarning,  GeoFailure? lastGeoFailure,  GeoBlockLevel geoBlockLevel,  bool shiftAutoFinished,  WorkLocation? selectedWorkLocation,  bool isLocating,  NearestOutsideWorkLocation? nearestOutsideHint,  List<NearbyWorkLocation> nearbyWorkLocations,  SectionData<MySchedules> schedules,  String? selectedWorkScheduleId,  DateTime? idleNow,  Shift? checklistGraceShift,  DateTime? checklistGraceDeadlineAt,  DateTime? checklistGraceNow,  bool personalConfirmationRequired)?  $default,) {final _that = this;
switch (_that) {
case _ShiftTrackerState() when $default != null:
return $default(_that.activeShift,_that.organizations,_that.selectedOrganizationId,_that.elapsedSeconds,_that.actionStatus,_that.actionError,_that.actionErrorCode,_that.isOffline,_that.showLowAccuracyWarning,_that.lastGeoFailure,_that.geoBlockLevel,_that.shiftAutoFinished,_that.selectedWorkLocation,_that.isLocating,_that.nearestOutsideHint,_that.nearbyWorkLocations,_that.schedules,_that.selectedWorkScheduleId,_that.idleNow,_that.checklistGraceShift,_that.checklistGraceDeadlineAt,_that.checklistGraceNow,_that.personalConfirmationRequired);case _:
  return null;

}
}

}

/// @nodoc


class _ShiftTrackerState extends ShiftTrackerState {
  const _ShiftTrackerState({this.activeShift = const SectionData<Shift>(), this.organizations = const SectionData<List<Organization>>(), this.selectedOrganizationId, this.elapsedSeconds = 0, this.actionStatus = FeatureStatus.initial, this.actionError, this.actionErrorCode, this.isOffline = false, this.showLowAccuracyWarning = false, this.lastGeoFailure, this.geoBlockLevel = GeoBlockLevel.unknown, this.shiftAutoFinished = false, this.selectedWorkLocation, this.isLocating = false, this.nearestOutsideHint, final  List<NearbyWorkLocation> nearbyWorkLocations = const <NearbyWorkLocation>[], this.schedules = const SectionData<MySchedules>(), this.selectedWorkScheduleId, this.idleNow, this.checklistGraceShift, this.checklistGraceDeadlineAt, this.checklistGraceNow, this.personalConfirmationRequired = false}): _nearbyWorkLocations = nearbyWorkLocations,super._();
  

/// Активная смена (SectionData — loading/error на init, success при наличии)
@override@JsonKey() final  SectionData<Shift> activeShift;
/// Организации пользователя
@override@JsonKey() final  SectionData<List<Organization>> organizations;
/// Выбранная организация (null = персональная)
@override final  String? selectedOrganizationId;
/// Таймер — обновляется каждую секунду
@override@JsonKey() final  int elapsedSeconds;
/// Статус действия (start/pause/resume/finish) — transient
@override@JsonKey() final  FeatureStatus actionStatus;
@override final  String? actionError;
/// Машинный `error.code` последнего действия (для маппинга сетевых ошибок)
@override final  String? actionErrorCode;
/// Нет сетевого подключения (по данным connectivity_plus)
@override@JsonKey() final  bool isOffline;
/// Предупреждение о низкой точности GPS
@override@JsonKey() final  bool showLowAccuracyWarning;
/// Отказ геолокации на последней попытке старта — сам объект таксономии
/// `GeoService`, а не только ветка `StartShiftResult`. Нужен UI-слою,
/// чтобы построить диалог по типу отказа и (в `shift_geo_photo_fallback`)
/// передать на бэк фактический `GeoFailure.code`, а не выведенную из
/// enum-ветки строку. `null` — гео-отказа на последней попытке не было.
@override final  GeoFailure? lastGeoFailure;
/// Уровень блокировки для [lastGeoFailure] — результат пост-диагностики
/// (`geo_troubleshooting`). Осмыслен только для
/// `GeoPermissionDeniedForever` на web; в остальных случаях
/// [GeoBlockLevel.unknown].
@override@JsonKey() final  GeoBlockLevel geoBlockLevel;
/// Одноразовый нотис: смену авто-завершил бэкенд (поллинг обнаружил, что
/// активной/приостановленной смены больше нет). UI показывает тост и
/// сбрасывает флаг.
@override@JsonKey() final  bool shiftAutoFinished;
/// Рабочая точка старта смены. Для организаций без гео-проверки —
/// выбирается сотрудником вручную в модалке (`showWorkLocationSelector`).
/// Для организаций с гео-проверкой — резолвится самим кубитом внутри
/// `ShiftTrackerCubit.startShift` по свежим координатам
/// (`GET .../work-locations/nearby`, `shift_start_location_choice`):
/// автоматически при ровно одной подходящей точке, либо выбором
/// сотрудника в модалке при нескольких. `null` — не выбрана/не
/// резолвлена; при смене организации сбрасывается.
@override final  WorkLocation? selectedWorkLocation;
/// Индикатор «Определяем местоположение…» — идёт только во время самого
/// запроса координат (`shift_start_location_choice`), не всей операции
/// старта. Кнопка блокирована и без него — через [isActionLoading].
@override@JsonKey() final  bool isLocating;
/// Ближайшая точка ВНЕ радиуса — заполняется, когда сотрудник не попал ни
/// в одну зону (`nearby.items` пуст) и сервер прислал подсказку.
/// `null` — либо подходящая точка нашлась, либо у организации нет точек
/// за пределами радиуса вовсе (`shift_start_location_choice`).
@override final  NearestOutsideWorkLocation? nearestOutsideHint;
/// Кандидаты для модалки выбора точки — заполняется при `>1` подходящей
/// точке (см. `StartShiftResult.workLocationSelectionRequired`), порядок
/// сервера (по возрастанию расстояния) не пересортировывается. Пусто вне
/// этого сценария.
 final  List<NearbyWorkLocation> _nearbyWorkLocations;
/// Кандидаты для модалки выбора точки — заполняется при `>1` подходящей
/// точке (см. `StartShiftResult.workLocationSelectionRequired`), порядок
/// сервера (по возрастанию расстояния) не пересортировывается. Пусто вне
/// этого сценария.
@override@JsonKey() List<NearbyWorkLocation> get nearbyWorkLocations {
  if (_nearbyWorkLocations is EqualUnmodifiableListView) return _nearbyWorkLocations;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_nearbyWorkLocations);
}

/// Эффективный набор графиков сотрудника для выбранной организации+точки
/// (`work_schedules`). Только для орг-смены — для персональной остаётся
/// в начальном состоянии.
@override@JsonKey() final  SectionData<MySchedules> schedules;
/// Выбранный график старта. `null` — не выбран (0 графиков, либо >1 и
/// выбор ещё не сделан).
@override final  String? selectedWorkScheduleId;
/// «Сейчас» на idle-экране — обновляется `ShiftTrackerCubit` раз в
/// секунду, пока показывается организационная смена и графики загружены
/// (тот же принцип, что и тикающий [elapsedSeconds] для активной смены,
/// только для пересчёта стартуемости окна графика, см.
/// `schedule_window_enforcement/mobile.md`). `null`, пока тик не
/// запущен (сеть ещё грузится / смена активна / кубит закрыт).
@override final  DateTime? idleNow;
/// Последняя завершённая своя смена с ещё открытым окном дозаполнения
/// чек-листа (`checklist_grace_period`) — драйвер «заметного блока» на
/// idle-экране (mobile.md, п.2). `null` — смены не было, обязательные
/// пункты уже закрыты, либо окно истекло.
@override final  Shift? checklistGraceShift;
/// Дедлайн окна `checklistGraceShift` — момент из ответа
/// `GET /shifts/{id}/checklists` (`fill_deadline_at`), UTC. `null`
/// вместе с `checklistGraceShift`.
@override final  DateTime? checklistGraceDeadlineAt;
/// Тик обратного отсчёта окна — обновляется раз в секунду, пока окно
/// открыто (`ShiftTrackerCubit._tickChecklistGrace`). Отдельное от
/// `checklistGraceDeadlineAt` поле — чтобы блок пересчитывал остаток
/// каждую секунду без лишних действий над остальным стейтом.
@override final  DateTime? checklistGraceNow;
/// Сервер отклонил старт без организации (409
/// `PERSONAL_SHIFT_NOT_CONFIRMED` — он считает пользователя участником),
/// а после перечитки клиент так и не увидел доступных организаций
/// (shift_personal_guard). Без выхода «Начать» снова получала бы 409:
/// экран показывает ссылку «Начать персональную смену» с модалкой
/// подтверждения, она шлёт `personal_confirmed: true`. Сбрасывается,
/// как только организации загрузились.
@override@JsonKey() final  bool personalConfirmationRequired;

/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ShiftTrackerStateCopyWith<_ShiftTrackerState> get copyWith => __$ShiftTrackerStateCopyWithImpl<_ShiftTrackerState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ShiftTrackerState&&(identical(other.activeShift, activeShift) || other.activeShift == activeShift)&&(identical(other.organizations, organizations) || other.organizations == organizations)&&(identical(other.selectedOrganizationId, selectedOrganizationId) || other.selectedOrganizationId == selectedOrganizationId)&&(identical(other.elapsedSeconds, elapsedSeconds) || other.elapsedSeconds == elapsedSeconds)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus)&&(identical(other.actionError, actionError) || other.actionError == actionError)&&(identical(other.actionErrorCode, actionErrorCode) || other.actionErrorCode == actionErrorCode)&&(identical(other.isOffline, isOffline) || other.isOffline == isOffline)&&(identical(other.showLowAccuracyWarning, showLowAccuracyWarning) || other.showLowAccuracyWarning == showLowAccuracyWarning)&&(identical(other.lastGeoFailure, lastGeoFailure) || other.lastGeoFailure == lastGeoFailure)&&(identical(other.geoBlockLevel, geoBlockLevel) || other.geoBlockLevel == geoBlockLevel)&&(identical(other.shiftAutoFinished, shiftAutoFinished) || other.shiftAutoFinished == shiftAutoFinished)&&(identical(other.selectedWorkLocation, selectedWorkLocation) || other.selectedWorkLocation == selectedWorkLocation)&&(identical(other.isLocating, isLocating) || other.isLocating == isLocating)&&(identical(other.nearestOutsideHint, nearestOutsideHint) || other.nearestOutsideHint == nearestOutsideHint)&&const DeepCollectionEquality().equals(other._nearbyWorkLocations, _nearbyWorkLocations)&&(identical(other.schedules, schedules) || other.schedules == schedules)&&(identical(other.selectedWorkScheduleId, selectedWorkScheduleId) || other.selectedWorkScheduleId == selectedWorkScheduleId)&&(identical(other.idleNow, idleNow) || other.idleNow == idleNow)&&(identical(other.checklistGraceShift, checklistGraceShift) || other.checklistGraceShift == checklistGraceShift)&&(identical(other.checklistGraceDeadlineAt, checklistGraceDeadlineAt) || other.checklistGraceDeadlineAt == checklistGraceDeadlineAt)&&(identical(other.checklistGraceNow, checklistGraceNow) || other.checklistGraceNow == checklistGraceNow)&&(identical(other.personalConfirmationRequired, personalConfirmationRequired) || other.personalConfirmationRequired == personalConfirmationRequired));
}


@override
int get hashCode => Object.hashAll([runtimeType,activeShift,organizations,selectedOrganizationId,elapsedSeconds,actionStatus,actionError,actionErrorCode,isOffline,showLowAccuracyWarning,lastGeoFailure,geoBlockLevel,shiftAutoFinished,selectedWorkLocation,isLocating,nearestOutsideHint,const DeepCollectionEquality().hash(_nearbyWorkLocations),schedules,selectedWorkScheduleId,idleNow,checklistGraceShift,checklistGraceDeadlineAt,checklistGraceNow,personalConfirmationRequired]);

@override
String toString() {
  return 'ShiftTrackerState(activeShift: $activeShift, organizations: $organizations, selectedOrganizationId: $selectedOrganizationId, elapsedSeconds: $elapsedSeconds, actionStatus: $actionStatus, actionError: $actionError, actionErrorCode: $actionErrorCode, isOffline: $isOffline, showLowAccuracyWarning: $showLowAccuracyWarning, lastGeoFailure: $lastGeoFailure, geoBlockLevel: $geoBlockLevel, shiftAutoFinished: $shiftAutoFinished, selectedWorkLocation: $selectedWorkLocation, isLocating: $isLocating, nearestOutsideHint: $nearestOutsideHint, nearbyWorkLocations: $nearbyWorkLocations, schedules: $schedules, selectedWorkScheduleId: $selectedWorkScheduleId, idleNow: $idleNow, checklistGraceShift: $checklistGraceShift, checklistGraceDeadlineAt: $checklistGraceDeadlineAt, checklistGraceNow: $checklistGraceNow, personalConfirmationRequired: $personalConfirmationRequired)';
}


}

/// @nodoc
abstract mixin class _$ShiftTrackerStateCopyWith<$Res> implements $ShiftTrackerStateCopyWith<$Res> {
  factory _$ShiftTrackerStateCopyWith(_ShiftTrackerState value, $Res Function(_ShiftTrackerState) _then) = __$ShiftTrackerStateCopyWithImpl;
@override @useResult
$Res call({
 SectionData<Shift> activeShift, SectionData<List<Organization>> organizations, String? selectedOrganizationId, int elapsedSeconds, FeatureStatus actionStatus, String? actionError, String? actionErrorCode, bool isOffline, bool showLowAccuracyWarning, GeoFailure? lastGeoFailure, GeoBlockLevel geoBlockLevel, bool shiftAutoFinished, WorkLocation? selectedWorkLocation, bool isLocating, NearestOutsideWorkLocation? nearestOutsideHint, List<NearbyWorkLocation> nearbyWorkLocations, SectionData<MySchedules> schedules, String? selectedWorkScheduleId, DateTime? idleNow, Shift? checklistGraceShift, DateTime? checklistGraceDeadlineAt, DateTime? checklistGraceNow, bool personalConfirmationRequired
});


@override $SectionDataCopyWith<Shift, $Res> get activeShift;@override $SectionDataCopyWith<List<Organization>, $Res> get organizations;@override $WorkLocationCopyWith<$Res>? get selectedWorkLocation;@override $NearestOutsideWorkLocationCopyWith<$Res>? get nearestOutsideHint;@override $SectionDataCopyWith<MySchedules, $Res> get schedules;@override $ShiftCopyWith<$Res>? get checklistGraceShift;

}
/// @nodoc
class __$ShiftTrackerStateCopyWithImpl<$Res>
    implements _$ShiftTrackerStateCopyWith<$Res> {
  __$ShiftTrackerStateCopyWithImpl(this._self, this._then);

  final _ShiftTrackerState _self;
  final $Res Function(_ShiftTrackerState) _then;

/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activeShift = null,Object? organizations = null,Object? selectedOrganizationId = freezed,Object? elapsedSeconds = null,Object? actionStatus = null,Object? actionError = freezed,Object? actionErrorCode = freezed,Object? isOffline = null,Object? showLowAccuracyWarning = null,Object? lastGeoFailure = freezed,Object? geoBlockLevel = null,Object? shiftAutoFinished = null,Object? selectedWorkLocation = freezed,Object? isLocating = null,Object? nearestOutsideHint = freezed,Object? nearbyWorkLocations = null,Object? schedules = null,Object? selectedWorkScheduleId = freezed,Object? idleNow = freezed,Object? checklistGraceShift = freezed,Object? checklistGraceDeadlineAt = freezed,Object? checklistGraceNow = freezed,Object? personalConfirmationRequired = null,}) {
  return _then(_ShiftTrackerState(
activeShift: null == activeShift ? _self.activeShift : activeShift // ignore: cast_nullable_to_non_nullable
as SectionData<Shift>,organizations: null == organizations ? _self.organizations : organizations // ignore: cast_nullable_to_non_nullable
as SectionData<List<Organization>>,selectedOrganizationId: freezed == selectedOrganizationId ? _self.selectedOrganizationId : selectedOrganizationId // ignore: cast_nullable_to_non_nullable
as String?,elapsedSeconds: null == elapsedSeconds ? _self.elapsedSeconds : elapsedSeconds // ignore: cast_nullable_to_non_nullable
as int,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as FeatureStatus,actionError: freezed == actionError ? _self.actionError : actionError // ignore: cast_nullable_to_non_nullable
as String?,actionErrorCode: freezed == actionErrorCode ? _self.actionErrorCode : actionErrorCode // ignore: cast_nullable_to_non_nullable
as String?,isOffline: null == isOffline ? _self.isOffline : isOffline // ignore: cast_nullable_to_non_nullable
as bool,showLowAccuracyWarning: null == showLowAccuracyWarning ? _self.showLowAccuracyWarning : showLowAccuracyWarning // ignore: cast_nullable_to_non_nullable
as bool,lastGeoFailure: freezed == lastGeoFailure ? _self.lastGeoFailure : lastGeoFailure // ignore: cast_nullable_to_non_nullable
as GeoFailure?,geoBlockLevel: null == geoBlockLevel ? _self.geoBlockLevel : geoBlockLevel // ignore: cast_nullable_to_non_nullable
as GeoBlockLevel,shiftAutoFinished: null == shiftAutoFinished ? _self.shiftAutoFinished : shiftAutoFinished // ignore: cast_nullable_to_non_nullable
as bool,selectedWorkLocation: freezed == selectedWorkLocation ? _self.selectedWorkLocation : selectedWorkLocation // ignore: cast_nullable_to_non_nullable
as WorkLocation?,isLocating: null == isLocating ? _self.isLocating : isLocating // ignore: cast_nullable_to_non_nullable
as bool,nearestOutsideHint: freezed == nearestOutsideHint ? _self.nearestOutsideHint : nearestOutsideHint // ignore: cast_nullable_to_non_nullable
as NearestOutsideWorkLocation?,nearbyWorkLocations: null == nearbyWorkLocations ? _self._nearbyWorkLocations : nearbyWorkLocations // ignore: cast_nullable_to_non_nullable
as List<NearbyWorkLocation>,schedules: null == schedules ? _self.schedules : schedules // ignore: cast_nullable_to_non_nullable
as SectionData<MySchedules>,selectedWorkScheduleId: freezed == selectedWorkScheduleId ? _self.selectedWorkScheduleId : selectedWorkScheduleId // ignore: cast_nullable_to_non_nullable
as String?,idleNow: freezed == idleNow ? _self.idleNow : idleNow // ignore: cast_nullable_to_non_nullable
as DateTime?,checklistGraceShift: freezed == checklistGraceShift ? _self.checklistGraceShift : checklistGraceShift // ignore: cast_nullable_to_non_nullable
as Shift?,checklistGraceDeadlineAt: freezed == checklistGraceDeadlineAt ? _self.checklistGraceDeadlineAt : checklistGraceDeadlineAt // ignore: cast_nullable_to_non_nullable
as DateTime?,checklistGraceNow: freezed == checklistGraceNow ? _self.checklistGraceNow : checklistGraceNow // ignore: cast_nullable_to_non_nullable
as DateTime?,personalConfirmationRequired: null == personalConfirmationRequired ? _self.personalConfirmationRequired : personalConfirmationRequired // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SectionDataCopyWith<Shift, $Res> get activeShift {
  
  return $SectionDataCopyWith<Shift, $Res>(_self.activeShift, (value) {
    return _then(_self.copyWith(activeShift: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SectionDataCopyWith<List<Organization>, $Res> get organizations {
  
  return $SectionDataCopyWith<List<Organization>, $Res>(_self.organizations, (value) {
    return _then(_self.copyWith(organizations: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkLocationCopyWith<$Res>? get selectedWorkLocation {
    if (_self.selectedWorkLocation == null) {
    return null;
  }

  return $WorkLocationCopyWith<$Res>(_self.selectedWorkLocation!, (value) {
    return _then(_self.copyWith(selectedWorkLocation: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NearestOutsideWorkLocationCopyWith<$Res>? get nearestOutsideHint {
    if (_self.nearestOutsideHint == null) {
    return null;
  }

  return $NearestOutsideWorkLocationCopyWith<$Res>(_self.nearestOutsideHint!, (value) {
    return _then(_self.copyWith(nearestOutsideHint: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SectionDataCopyWith<MySchedules, $Res> get schedules {
  
  return $SectionDataCopyWith<MySchedules, $Res>(_self.schedules, (value) {
    return _then(_self.copyWith(schedules: value));
  });
}/// Create a copy of ShiftTrackerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ShiftCopyWith<$Res>? get checklistGraceShift {
    if (_self.checklistGraceShift == null) {
    return null;
  }

  return $ShiftCopyWith<$Res>(_self.checklistGraceShift!, (value) {
    return _then(_self.copyWith(checklistGraceShift: value));
  });
}
}

// dart format on
