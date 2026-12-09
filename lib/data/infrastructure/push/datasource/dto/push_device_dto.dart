import 'package:freezed_annotation/freezed_annotation.dart';

part 'push_device_dto.freezed.dart';
part 'push_device_dto.g.dart';

/// Ответ `POST /push/devices`: `{id, app, platform, created_at}`. `app` и
/// `platform` клиент сам и отправил, поэтому не читает.
@freezed
abstract class PushDeviceDto with _$PushDeviceDto {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PushDeviceDto({
    required String id,
    required DateTime createdAt,
  }) = _PushDeviceDto;

  factory PushDeviceDto.fromJson(Map<String, dynamic> json) =>
      _$PushDeviceDtoFromJson(json);
}
