import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/core/constants/prefs_keys.dart';

/// Локальное состояние web push на этом устройстве (фича `web_push`).
///
/// SharedPreferences (на web — localStorage) общие для вкладок, но значения
/// каждая вкладка кэширует у себя: перед решениями, которые зависят от
/// записи другой вкладки (выход, отключение), вызывай [reload].
class PushDeviceStorage {
  PushDeviceStorage({required SharedPreferences prefs}) : _prefs = prefs;

  final SharedPreferences _prefs;

  /// id устройства на сервере, если оно зарегистрировано.
  String? get deviceId => _prefs.getString(PrefsKeys.pushDeviceId);

  /// FCM-токен, с которым зарегистрировано устройство.
  String? get token => _prefs.getString(PrefsKeys.pushDeviceToken);

  /// Push выключен пользователем на этом устройстве.
  bool get isDisabledByUser =>
      _prefs.getBool(PrefsKeys.pushDisabledByUser) ?? false;

  /// Плашка «Включите уведомления» скрыта до этого момента (UTC).
  DateTime? get bannerSnoozedUntil {
    final millis = _prefs.getInt(PrefsKeys.pushBannerSnoozedUntil);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }

  Future<void> reload() => _prefs.reload();

  Future<void> saveDevice({required String id, required String token}) async {
    await _prefs.setString(PrefsKeys.pushDeviceId, id);
    await _prefs.setString(PrefsKeys.pushDeviceToken, token);
  }

  Future<void> clearDevice() async {
    await _prefs.remove(PrefsKeys.pushDeviceId);
    await _prefs.remove(PrefsKeys.pushDeviceToken);
  }

  Future<void> setDisabledByUser({required bool disabled}) =>
      _prefs.setBool(PrefsKeys.pushDisabledByUser, disabled);

  Future<void> snoozeBanner(DateTime until) => _prefs.setInt(
    PrefsKeys.pushBannerSnoozedUntil,
    until.toUtc().millisecondsSinceEpoch,
  );

  /// Выход: устройство и флаг «выключено» относятся к вышедшему аккаунту.
  /// Следующий вход регистрирует устройство заново (дефолт — push получает
  /// новый аккаунт). Разрешение браузера и «Не сейчас» не трогаем.
  Future<void> clearForLogout() async {
    await clearDevice();
    await _prefs.remove(PrefsKeys.pushDisabledByUser);
  }
}
