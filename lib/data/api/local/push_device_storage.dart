import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/core/constants/prefs_keys.dart';

/// Локальное состояние web push на этом устройстве (фича `web_push`).
///
/// SharedPreferences (на web — localStorage) общие для вкладок, но значения
/// каждая вкладка кэширует у себя: перед решениями, которые зависят от
/// записи другой вкладки (выход, отключение, регистрация), вызывай [reload].
class PushDeviceStorage {
  PushDeviceStorage({required SharedPreferences prefs}) : _prefs = prefs;

  final SharedPreferences _prefs;

  /// id устройства на сервере, если оно зарегистрировано.
  String? get deviceId => _prefs.getString(PrefsKeys.pushDeviceId);

  /// FCM-токен, с которым зарегистрировано устройство.
  String? get token => _prefs.getString(PrefsKeys.pushDeviceToken);

  /// Пользователь (`sub` JWT), за которым зарегистрировано устройство.
  String? get deviceUserId => _prefs.getString(PrefsKeys.pushDeviceUserId);

  /// Устройство надо отписать: сессия его пользователя кончилась, а
  /// `deleteToken` не удался. Пока пометка стоит, браузер ещё получает push
  /// этого пользователя.
  bool get isRevokePending =>
      _prefs.getBool(PrefsKeys.pushDeviceRevokePending) ?? false;

  /// Есть запись об устройстве (хотя бы id или токен).
  bool get hasDevice => deviceId != null || token != null;

  /// Плашка «Включите уведомления» скрыта до этого момента (UTC).
  DateTime? get bannerSnoozedUntil {
    final millis = _prefs.getInt(PrefsKeys.pushBannerSnoozedUntil);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }

  /// Пользователь [userId] выключил push на этом устройстве. Флаг хранится
  /// по пользователю и выход его не сбрасывает: выключение одним
  /// пользователем не мешает другому на том же устройстве, а сам он после
  /// повторного входа остаётся с выключенными push.
  bool isDisabledFor(String? userId) =>
      userId != null && _disabledUsers().contains(userId);

  Future<void> reload() => _prefs.reload();

  Future<void> saveDevice({
    required String id,
    required String token,
    required String? userId,
  }) async {
    await _prefs.setString(PrefsKeys.pushDeviceId, id);
    await _prefs.setString(PrefsKeys.pushDeviceToken, token);
    await _prefs.remove(PrefsKeys.pushDeviceRevokePending);
    if (userId == null) {
      await _prefs.remove(PrefsKeys.pushDeviceUserId);
    } else {
      await _prefs.setString(PrefsKeys.pushDeviceUserId, userId);
    }
  }

  Future<void> clearDevice() async {
    await _prefs.remove(PrefsKeys.pushDeviceId);
    await _prefs.remove(PrefsKeys.pushDeviceToken);
    await _prefs.remove(PrefsKeys.pushDeviceUserId);
    await _prefs.remove(PrefsKeys.pushDeviceRevokePending);
  }

  Future<void> markRevokePending() =>
      _prefs.setBool(PrefsKeys.pushDeviceRevokePending, true);

  /// Без [userId] (не разобрать `sub`) флаг не сохраняется.
  Future<void> setDisabledFor(String? userId, {required bool disabled}) async {
    if (userId == null) return;
    final users = _disabledUsers();
    final changed = disabled ? users.add(userId) : users.remove(userId);
    if (!changed) return;
    await _prefs.setString(
      PrefsKeys.pushDisabledUsers,
      jsonEncode({for (final user in users) user: true}),
    );
  }

  Future<void> snoozeBanner(DateTime until) => _prefs.setInt(
    PrefsKeys.pushBannerSnoozedUntil,
    until.toUtc().millisecondsSinceEpoch,
  );

  Set<String> _disabledUsers() {
    final raw = _prefs.getString(PrefsKeys.pushDisabledUsers);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final MapEntry(:key, :value) in decoded.entries)
          if (key is String && value == true) key,
      };
    } on FormatException {
      return {};
    }
  }
}
