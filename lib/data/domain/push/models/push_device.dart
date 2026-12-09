import 'package:freezed_annotation/freezed_annotation.dart';

part 'push_device.freezed.dart';

/// Устройство пользователя, на которое сервер шлёт push
/// (`POST /push/devices`, фича `web_push`).
@freezed
abstract class PushDevice with _$PushDevice {
  const factory PushDevice({required String id, required DateTime createdAt}) =
      _PushDevice;
}

/// Платформа устройства в контракте `POST /push/devices`. Сейчас клиент
/// регистрирует только [web]; остальные значения — для будущих нативных
/// сборок.
enum PushDevicePlatform {
  web('web'),
  android('android'),
  ios('ios');

  const PushDevicePlatform(this.value);

  final String value;
}
