// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_device_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PushDeviceDto _$PushDeviceDtoFromJson(Map<String, dynamic> json) =>
    _PushDeviceDto(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$PushDeviceDtoToJson(_PushDeviceDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'created_at': instance.createdAt.toIso8601String(),
    };
