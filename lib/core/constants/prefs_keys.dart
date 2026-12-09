class PrefsKeys {
  const PrefsKeys._();

  static const String theme = 'theme_app_key';

  /// Отметка «разовое промо установки PWA уже показывали» (pwa_install_promo).
  /// Флаг привязан к браузеру/устройству, а не к пользователю: промо про
  /// установку самого приложения, а не про его содержимое.
  static const String pwaInstallPromoShown = 'pwa_install_promo_shown';

  /// Устройство web push (web_push): id из `POST /push/devices`, FCM-токен,
  /// с которым оно зарегистрировано, и пользователь (`sub` JWT), за которым.
  /// Нужны для отключения, для `POST /auth/logout` и для очистки при выходе.
  static const String pushDeviceId = 'push_device_id';
  static const String pushDeviceToken = 'push_device_token';
  static const String pushDeviceUserId = 'push_device_user_id';

  /// Отписать устройство при выходе не удалось (`deleteToken` упал, нет
  /// сети): запись остаётся до успешного повтора.
  static const String pushDeviceRevokePending = 'push_device_revoke_pending';

  /// Кто из пользователей выключил push на этом устройстве в профиле: JSON
  /// `{userId: true}`, `userId` — `sub` JWT. Автоматической регистрации для
  /// них нет. Выход флаг не сбрасывает.
  static const String pushDisabledUsers = 'push_disabled_users';

  /// До какого момента (UTC, мс) скрыта плашка «Включите уведомления» после
  /// «Не сейчас». Привязана к браузеру, переживает выход.
  static const String pushBannerSnoozedUntil = 'push_banner_snoozed_until';
}
