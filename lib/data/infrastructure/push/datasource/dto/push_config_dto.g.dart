// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_config_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PushConfigDto _$PushConfigDtoFromJson(Map<String, dynamic> json) =>
    _PushConfigDto(
      enabled: json['enabled'] as bool,
      webVapidKey: json['web_vapid_key'] as String?,
    );

Map<String, dynamic> _$PushConfigDtoToJson(_PushConfigDto instance) =>
    <String, dynamic>{
      'enabled': instance.enabled,
      'web_vapid_key': instance.webVapidKey,
    };
