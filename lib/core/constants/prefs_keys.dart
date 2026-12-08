class PrefsKeys {
  const PrefsKeys._();

  static const String theme = 'theme_app_key';

  /// Отметка «разовое промо установки PWA уже показывали» (pwa_install_promo).
  /// Флаг привязан к браузеру/устройству, а не к пользователю: промо про
  /// установку самого приложения, а не про его содержимое.
  static const String pwaInstallPromoShown = 'pwa_install_promo_shown';

  /// Устройство web push (web_push): id из `POST /push/devices` и FCM-токен,
  /// с которым оно зарегистрировано. Нужны для отключения и для
  /// `POST /auth/logout`.
  static const String pushDeviceId = 'push_device_id';
  static const String pushDeviceToken = 'push_device_token';

  /// Пользователь выключил push на этом устройстве в профиле: автоматической
  /// регистрации при запуске нет. Сбрасывается при выходе.
  static const String pushDisabledByUser = 'push_disabled_by_user';

  /// До какого момента (UTC, мс) скрыта плашка «Включите уведомления» после
  /// «Не сейчас». Привязана к браузеру, переживает выход.
  static const String pushBannerSnoozedUntil = 'push_banner_snoozed_until';
}
