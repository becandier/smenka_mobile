import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';

part 'push_state.freezed.dart';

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
