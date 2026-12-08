import 'package:freezed_annotation/freezed_annotation.dart';

part 'push_config.freezed.dart';

/// Настройки push от сервера (`GET /push/config`, фича `web_push`).
@freezed
abstract class PushConfig with _$PushConfig {
  const factory PushConfig({
    /// У сервера есть учётные данные Firebase и VAPID-ключ.
    required bool enabled,

    /// Публичный VAPID-ключ для `getToken` в браузере.
    String? webVapidKey,
  }) = _PushConfig;

  const PushConfig._();

  /// Ключ для подписки, если push включён. `null` — push на этом сервере
  /// выключен, плашки и переключателя нет.
  String? get vapidKey {
    final key = webVapidKey;
    if (!enabled || key == null || key.isEmpty) return null;
    return key;
  }
}
