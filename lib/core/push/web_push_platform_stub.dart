import 'package:smenka_mobile/core/push/web_push_platform_api.dart';

/// Заглушка web push для Android/iOS и тестов на VM: нативные push вне scope
/// фичи `web_push`, поэтому [isWeb] = `false` выключает плашку, переключатель
/// и регистрацию устройства.
class WebPushPlatform implements WebPushPlatformApi {
  // Не const: сигнатуры веток conditional export должны совпадать, а
  // web-реализация const быть не может.
  WebPushPlatform();

  @override
  bool get isWeb => false;

  @override
  bool get isIos => false;

  @override
  bool get isStandalone => false;

  @override
  String get userAgent => '';

  @override
  Future<bool> isSupported() async => false;

  @override
  WebPushPermission get permission => WebPushPermission.unsupported;

  @override
  Future<WebPushPermission> requestPermission() async =>
      WebPushPermission.unsupported;

  @override
  Future<String> getToken({required String vapidKey}) =>
      Future.error(UnsupportedError('Web push доступен только в web-сборке'));

  @override
  Future<void> deleteToken() async {}

  @override
  Future<void> unsubscribePush() async {}

  @override
  Stream<void> get online => const Stream<void>.empty();

  @override
  Future<void> closeNotifications() async {}

  @override
  Future<T> runExclusive<T>(Future<T> Function() action) => action();

  @override
  Stream<WebPushEvent> get events => const Stream<WebPushEvent>.empty();

  @override
  String? takeLaunchNotificationId() => null;

  @override
  void start() {}

  @override
  Future<void> dispose() async {}
}
