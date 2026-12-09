import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/push/models/_models.dart';

/// Регистрация устройства для push (фича `web_push`).
abstract class PushRepository {
  /// Включён ли push на сервере и VAPID-ключ для браузера.
  Future<Task<PushConfig>> getConfig();

  /// Регистрирует FCM-токен этого устройства за текущим пользователем.
  /// Сервер делает upsert по токену: повтор идемпотентен, токен другого
  /// пользователя переносится на текущего.
  Future<Task<PushDevice>> registerDevice({
    required String token,
    required PushDevicePlatform platform,
    String? userAgent,
  });

  /// Удаляет своё устройство. Чужое или уже удалённое —
  /// `404 PUSH_DEVICE_NOT_FOUND`.
  Future<Task<void>> deleteDevice(String deviceId);
}
