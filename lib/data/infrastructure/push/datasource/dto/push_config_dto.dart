import 'package:freezed_annotation/freezed_annotation.dart';

part 'push_config_dto.freezed.dart';
part 'push_config_dto.g.dart';

@freezed
abstract class PushConfigDto with _$PushConfigDto {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PushConfigDto({required bool enabled, String? webVapidKey}) =
      _PushConfigDto;

  factory PushConfigDto.fromJson(Map<String, dynamic> json) =>
      _$PushConfigDtoFromJson(json);
}
