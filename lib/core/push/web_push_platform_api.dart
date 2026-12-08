/// Контракт платформенного слоя web push (`web_push`).
///
/// Реализаций две, подключаются conditional export'ом
/// (`web_push_platform.dart`):
/// - `web_push_platform_web.dart` — Firebase Messaging и DOM (`Notification`,
///   сообщения service worker, Web Locks);
/// - `web_push_platform_stub.dart` — no-op для Android/iOS и `flutter test`:
///   нативные push вне scope фичи.
///
/// Остальное приложение знает только этот интерфейс, поэтому native-сборки и
/// тесты на VM собираются без web-импортов.
abstract interface class WebPushPlatformApi {
  /// Web-сборка. На native вся фича выключена.
  bool get isWeb;

  /// iPhone/iPad: push доступен только установленному на экран «Домой» PWA.
  bool get isIos;

  /// Запущено как установленное PWA.
  bool get isStandalone;

  /// `navigator.userAgent` — для диагностики устройства на сервере.
  String get userAgent;

  /// Браузер умеет web push через FCM (service worker, PushManager,
  /// Notification). В обычной вкладке Safari на iPhone — `false`.
  Future<bool> isSupported();

  /// Текущее разрешение браузера на уведомления.
  WebPushPermission get permission;

  /// Системный запрос разрешения. Вызывать синхронно из обработчика нажатия,
  /// до любого `await`: Safari на iPhone показывает запрос только по жесту
  /// пользователя.
  Future<WebPushPermission> requestPermission();

  /// FCM registration token этого браузера. Бросает, если токен получить не
  /// удалось (нет разрешения, FCM недоступен, сбой service worker).
  Future<String> getToken({required String vapidKey});

  /// Отписывает браузер от FCM: удаляет токен на сервере FCM, затем снимает
  /// подписку браузера. Без сети бросает, и подписка остаётся живой.
  Future<void> deleteToken();

  /// Снимает подписку браузера на push напрямую
  /// (`PushSubscription.unsubscribe()` у service worker push), без запроса
  /// к FCM: работает без сети и сразу прекращает доставку. Токен FCM
  /// остаётся у SDK — его удалит следующий [deleteToken], а [getToken] при
  /// новой подписке удалит его сам и выдаст новый.
  Future<void> unsubscribePush();

  /// Браузер снова в сети (событие `online` окна).
  Stream<void> get online;

  /// Закрывает уже показанные уведомления push (шторка): после конца сессии
  /// в них не должно оставаться чужого содержимого.
  Future<void> closeNotifications();

  /// Выполняет [action] под блокировкой, общей для всех вкладок приложения
  /// (Web Locks API). Без поддержки блокировок — просто выполняет.
  Future<T> runExclusive<T>(Future<T> Function() action);

  /// События push, пока приложение открыто.
  Stream<WebPushEvent> get events;

  /// id уведомления, с которым service worker открыл это окно
  /// (`/?push_notification_id=`). Отдаётся один раз.
  String? takeLaunchNotificationId();

  /// Подписывается на сообщения FCM и service worker. Вызывается один раз.
  void start();

  /// Отписывается и закрывает [events].
  Future<void> dispose();
}

/// `Notification.permission`. Значение `default` из DOM — [notDetermined].
enum WebPushPermission {
  /// Разрешено.
  granted,

  /// Запрещено: повторный запрос браузер не покажет.
  denied,

  /// Ещё не спрашивали или пользователь закрыл запрос без ответа.
  notDetermined,

  /// В браузере нет `Notification` (например, обычная вкладка Safari на
  /// iPhone).
  unsupported,
}

/// Событие push в открытом приложении.
sealed class WebPushEvent {
  const WebPushEvent();
}

/// Пришёл push, а окно приложения видно: Firebase SDK переслал сообщение
/// окнам вместо показа. Счётчик непрочитанных обновляется сразу.
final class WebPushReceived extends WebPushEvent {
  const WebPushReceived();
}

/// Пользователь нажал на уведомление, и service worker передал его этому
/// окну.
final class WebPushOpened extends WebPushEvent {
  const WebPushOpened(this.notificationId);

  final String notificationId;
}
