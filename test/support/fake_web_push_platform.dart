import 'dart:async';

import 'package:smenka_mobile/core/push/web_push_platform_api.dart';

/// Управляемый браузер для тестов web push: на VM настоящий
/// `WebPushPlatform` — заглушка без web.
class FakeWebPushPlatform implements WebPushPlatformApi {
  FakeWebPushPlatform({
    this.isWeb = true,
    this.isIos = false,
    this.isStandalone = false,
    this.supported = true,
    this.permission = WebPushPermission.granted,
    this.launchNotificationId,
  });

  @override
  final bool isWeb;
  @override
  bool isIos;
  @override
  bool isStandalone;
  bool supported;
  @override
  WebPushPermission permission;
  String? launchNotificationId;

  /// Ответ на системный запрос разрешения.
  WebPushPermission permissionAnswer = WebPushPermission.granted;

  /// Токен FCM или ошибка `getToken`.
  String token = 'fcm-token-1';
  Exception? tokenError;

  /// Не даёт `getToken` завершиться, пока тест не разрешит.
  Completer<void>? tokenGate;

  int requestPermissionCalls = 0;
  int getTokenCalls = 0;
  int deleteTokenCalls = 0;
  int exclusiveRuns = 0;
  final List<String> vapidKeys = [];

  final StreamController<WebPushEvent> _events =
      StreamController<WebPushEvent>.broadcast();

  void emit(WebPushEvent event) => _events.add(event);

  @override
  String get userAgent => 'TestAgent/1.0';

  @override
  Future<bool> isSupported() async => supported;

  /// Системный запрос разрешения открыт, пока тест не разрешит.
  Completer<void>? permissionGate;

  @override
  Future<WebPushPermission> requestPermission() async {
    requestPermissionCalls++;
    final gate = permissionGate;
    if (gate != null) await gate.future;
    permission = permissionAnswer;
    return permissionAnswer;
  }

  @override
  Future<String> getToken({required String vapidKey}) async {
    getTokenCalls++;
    vapidKeys.add(vapidKey);
    final gate = tokenGate;
    if (gate != null) await gate.future;
    final error = tokenError;
    if (error != null) throw error;
    return token;
  }

  int closeNotificationsCalls = 0;

  int unsubscribePushCalls = 0;
  Exception? unsubscribePushError;

  @override
  Future<void> unsubscribePush() async {
    unsubscribePushCalls++;
    final error = unsubscribePushError;
    if (error != null) throw error;
  }

  final StreamController<void> _online = StreamController<void>.broadcast();

  /// Событие `online` окна.
  void goOnline() => _online.add(null);

  @override
  Stream<void> get online => _online.stream;

  @override
  Future<void> closeNotifications() async => closeNotificationsCalls++;

  /// Не даёт `deleteToken` завершиться, пока тест не разрешит.
  Completer<void>? deleteTokenGate;
  Exception? deleteTokenError;

  @override
  Future<void> deleteToken() async {
    deleteTokenCalls++;
    final gate = deleteTokenGate;
    if (gate != null) await gate.future;
    final error = deleteTokenError;
    if (error != null) throw error;
  }

  /// Вызывается, когда «получена» блокировка, до действия: так тест
  /// моделирует другую вкладку, успевшую что-то записать.
  void Function()? beforeExclusive;

  /// Освобождение последнего запрошенного действия. Свободная блокировка —
  /// `null`: готовый Future из `setUp` жил бы в другой зоне, и
  /// `testWidgets`/`fakeAsync` не дождались бы его.
  Future<void>? _lockTail;

  /// Как Web Locks: действия выполняются по одному, в порядке запроса.
  @override
  Future<T> runExclusive<T>(Future<T> Function() action) async {
    exclusiveRuns++;
    final previous = _lockTail;
    final released = Completer<void>();
    _lockTail = released.future;
    try {
      if (previous != null) await previous;
      beforeExclusive?.call();
      return await action();
    } finally {
      released.complete();
      if (identical(_lockTail, released.future)) _lockTail = null;
    }
  }

  @override
  Stream<WebPushEvent> get events => _events.stream;

  @override
  String? takeLaunchNotificationId() {
    final id = launchNotificationId;
    launchNotificationId = null;
    return id;
  }

  @override
  void start() {}

  @override
  Future<void> dispose() async {
    await _events.close();
    await _online.close();
  }
}
