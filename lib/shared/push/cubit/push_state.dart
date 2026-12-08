import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';

part 'push_state.freezed.dart';

/// Что показывать в плашке на главной (вкладка «Смена»).
enum PushBanner {
  none,

  /// «Включите уведомления» — системный запрос разрешения по нажатию.
  enable,

  /// iPhone/iPad в обычной вкладке Safari: push там недоступен, только в
  /// установленном на экран «Домой» приложении.
  install,
}

/// Переключатель «Push-уведомления на этом устройстве» в профиле.
enum PushToggle {
  /// Не web, браузер не поддерживает push, сервер выключил push или конфиг
  /// не загрузился.
  hidden,
  on,
  off,

  /// Запрещено в браузере — неактивен, с подсказкой.
  blocked,
}

@freezed
abstract class PushState with _$PushState {
  const factory PushState({
    /// Web-сборка. На native вся фича выключена.
    @Default(false) bool isWeb,

    /// iPhone/iPad.
    @Default(false) bool isIos,

    /// Запущено как установленное PWA.
    @Default(false) bool isStandalone,

    /// Браузер поддерживает web push через FCM.
    @Default(false) bool isSupported,

    /// Push включён на сервере (`GET /push/config`). `null` — неизвестно:
    /// нет входа или конфиг не загрузился; тогда плашки и переключателя нет.
    bool? serverEnabled,

    @Default(WebPushPermission.unsupported) WebPushPermission permission,

    /// Устройство зарегистрировано на сервере за текущим пользователем.
    @Default(false) bool isRegistered,

    /// Пользователь выключил push на этом устройстве.
    @Default(false) bool isDisabledByUser,

    /// Плашку скрыли «Не сейчас» меньше 7 дней назад.
    @Default(false) bool isBannerSnoozed,

    /// Идёт включение или выключение по действию пользователя.
    @Default(false) bool isBusy,

    /// Нажатие на push, которое ещё не открыто: шелл откроет его, как только
    /// пользователь окажется в авторизованной зоне.
    PushOpenRequest? pendingOpen,
  }) = _PushState;

  const PushState._();

  /// Можно регистрировать устройство без действия пользователя: разрешение
  /// уже есть, и пользователь push не выключал.
  bool get canAutoRegister =>
      (serverEnabled ?? false) &&
      isSupported &&
      permission == WebPushPermission.granted &&
      !isDisabledByUser;

  PushBanner get banner {
    if (!isWeb || !(serverEnabled ?? false) || isBannerSnoozed) {
      return PushBanner.none;
    }
    // В обычной вкладке Safari на iOS push не поддерживается вовсе, поэтому
    // проверка установки — раньше проверки поддержки.
    if (isIos && !isStandalone) return PushBanner.install;
    if (isSupported &&
        permission == WebPushPermission.notDetermined &&
        !isDisabledByUser) {
      return PushBanner.enable;
    }
    return PushBanner.none;
  }

  PushToggle get toggle {
    if (!isWeb || !(serverEnabled ?? false) || !isSupported) {
      return PushToggle.hidden;
    }
    return switch (permission) {
      WebPushPermission.unsupported => PushToggle.hidden,
      WebPushPermission.denied => PushToggle.blocked,
      WebPushPermission.granted when isRegistered && !isDisabledByUser =>
        PushToggle.on,
      _ => PushToggle.off,
    };
  }
}

/// Запрос открыть уведомление по нажатию на push. [sequence] отличает
/// повторное нажатие на то же уведомление.
@freezed
abstract class PushOpenRequest with _$PushOpenRequest {
  const factory PushOpenRequest({
    required String notificationId,
    required int sequence,
  }) = _PushOpenRequest;
}
