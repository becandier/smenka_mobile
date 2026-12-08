import 'dart:async';

import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/core/services/app_foreground.dart';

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

  @override
  Future<WebPushPermission> requestPermission() async {
    requestPermissionCalls++;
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

  @override
  Future<void> deleteToken() async => deleteTokenCalls++;

  @override
  Future<T> runExclusive<T>(Future<T> Function() action) {
    exclusiveRuns++;
    return action();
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
  Future<void> dispose() => _events.close();
}

/// Передний план под управлением теста.
class FakeForeground implements AppForegroundSource {
  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  @override
  bool isForeground = true;

  bool disposed = false;

  void hide() => _set(value: false);

  void show() => _set(value: true);

  void _set({required bool value}) {
    isForeground = value;
    _changes.add(value);
  }

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  void dispose() {
    disposed = true;
    unawaited(_changes.close());
  }
}
