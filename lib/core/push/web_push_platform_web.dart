import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:smenka_mobile/core/push/push_launch_url.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/core/pwa/pwa_install_platform.dart';
import 'package:web/web.dart' as web;

/// Тип сообщения окну о нажатии на уведомление. Тот же литерал в
/// `web/firebase-messaging-sw.js`.
const _openMessageType = 'smenka:push-open';

/// Имя блокировки регистрации устройства, общей для вкладок.
const _registrationLock = 'smenka-web-push-registration';

/// Scope service worker'а push: его регистрирует Firebase JS SDK
/// (`web/firebase-messaging-sw.js`).
const _pushScope = '/firebase-cloud-messaging-push-scope';

/// Web-реализация web push: FCM-токен через `firebase_messaging`, разрешение
/// и сообщения service worker через DOM.
///
/// Подключается только в web-сборке (conditional export в
/// `web_push_platform.dart`).
class WebPushPlatform implements WebPushPlatformApi {
  WebPushPlatform();

  final StreamController<WebPushEvent> _events =
      StreamController<WebPushEvent>.broadcast();

  /// Определение iOS и standalone уже есть в слое промо установки PWA —
  /// берём его геттеры, события того слоя не нужны.
  final PwaInstallPlatform _environment = PwaInstallPlatform();

  StreamSubscription<RemoteMessage>? _foregroundMessages;
  bool _started = false;

  late final web.EventListener _serviceWorkerMessageListener =
      ((web.MessageEvent event) {
        final notificationId = _readOpenMessage(event.data);
        if (notificationId != null) _emit(WebPushOpened(notificationId));
      }).toJS;

  @override
  bool get isWeb => true;

  @override
  bool get isIos => _environment.isIos;

  @override
  bool get isStandalone => _environment.isStandalone;

  @override
  String get userAgent => web.window.navigator.userAgent;

  @override
  Future<bool> isSupported() async {
    try {
      // Firebase мог не инициализироваться (MainAppCubit не роняет старт) —
      // тогда и FCM недоступен.
      if (Firebase.apps.isEmpty) return false;
      return await FirebaseMessaging.instance.isSupported();
    } on Object {
      return false;
    }
  }

  @override
  WebPushPermission get permission {
    if (!_hasNotificationApi) return WebPushPermission.unsupported;
    return _parsePermission(web.Notification.permission);
  }

  @override
  Future<WebPushPermission> requestPermission() async {
    if (!_hasNotificationApi) return WebPushPermission.unsupported;
    // Запрос уходит до первого await — внутри жеста пользователя.
    final request = web.Notification.requestPermission();
    try {
      return _parsePermission((await request.toDart).toDart);
    } on Object {
      // Старые Safari отвечают через колбэк, а не Promise: читаем итог.
      return permission;
    }
  }

  @override
  Future<String> getToken({required String vapidKey}) async {
    // Без serviceWorkerScriptPath: тогда SDK регистрирует
    // /firebase-messaging-sw.js на узком scope. С путём firebase_messaging_web
    // регистрирует SW на scope по умолчанию (/), то есть поверх
    // flutter_service_worker.js.
    final token = await FirebaseMessaging.instance.getToken(vapidKey: vapidKey);
    if (token == null || token.isEmpty) {
      throw StateError('FCM не выдал токен');
    }
    return token;
  }

  @override
  Future<void> deleteToken() => FirebaseMessaging.instance.deleteToken();

  @override
  Future<void> unsubscribePush() async {
    final registration = await _pushRegistration();
    if (registration == null) return;
    final subscription = await registration.pushManager
        .getSubscription()
        .toDart;
    if (subscription == null) return;
    await subscription.unsubscribe().toDart;
  }

  @override
  Stream<void> get online => web.EventStreamProviders.onlineEvent
      .forTarget(web.window)
      .map<void>((_) {});

  @override
  Future<void> closeNotifications() async {
    final registration = await _pushRegistration();
    if (registration == null) return;
    final shown = await registration.getNotifications().toDart;
    for (final notification in shown.toDart) {
      notification.close();
    }
  }

  /// Регистрация service worker push; `null` — его ещё нет (push в этом
  /// браузере не включали) или нет поддержки service worker.
  Future<web.ServiceWorkerRegistration?> _pushRegistration() async {
    final navigator = web.window.navigator;
    if (!navigator.has('serviceWorker')) return null;
    return navigator.serviceWorker.getRegistration(_pushScope).toDart;
  }

  @override
  Future<T> runExclusive<T>(Future<T> Function() action) async {
    final navigator = web.window.navigator;
    if (!navigator.has('locks')) return action();

    final completer = Completer<T>();
    var started = false;
    JSPromise<JSAny?> onGranted(JSAny? _) {
      started = true;
      final result = action();
      completer.complete(result);
      // Блокировка держится, пока не завершится action; её ошибка уходит
      // вызывающему через completer, а не в request().
      return result.then<void>((_) {}, onError: (Object _) {}).toJS;
    }

    try {
      await navigator.locks.request(_registrationLock, onGranted.toJS).toDart;
    } on Object {
      // Блокировку не выдали (документ выгружается и т.п.) — без неё
      // сервер всё равно идемпотентен.
      if (!started) return action();
    }
    return completer.future;
  }

  @override
  Stream<WebPushEvent> get events => _events.stream;

  @override
  String? takeLaunchNotificationId() => takeWebPushLaunchNotificationId();

  @override
  void start() {
    if (_started) return;
    _started = true;
    // Окно видно — SDK пересылает push окнам вместо показа. Поток начинает
    // получать сообщения после первого getToken (инициализация SDK).
    _foregroundMessages = FirebaseMessaging.onMessage.listen(
      (_) => _emit(const WebPushReceived()),
    );
    if (web.window.navigator.has('serviceWorker')) {
      web.window.navigator.serviceWorker.addEventListener(
        'message',
        _serviceWorkerMessageListener,
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_started && web.window.navigator.has('serviceWorker')) {
      web.window.navigator.serviceWorker.removeEventListener(
        'message',
        _serviceWorkerMessageListener,
      );
    }
    _started = false;
    await _foregroundMessages?.cancel();
    await _environment.dispose();
    await _events.close();
  }

  void _emit(WebPushEvent event) {
    if (_events.isClosed) return;
    _events.add(event);
  }

  bool get _hasNotificationApi => globalContext.has('Notification');

  static WebPushPermission _parsePermission(String value) => switch (value) {
    'granted' => WebPushPermission.granted,
    'denied' => WebPushPermission.denied,
    _ => WebPushPermission.notDetermined,
  };

  /// `{type: 'smenka:push-open', notification_id}` от нашего SW → id
  /// (только UUID, [parsePushNotificationId]). Прочие сообщения (Firebase SDK,
  /// другие воркеры) — `null`.
  static String? _readOpenMessage(JSAny? data) {
    final message = data.dartify();
    if (message is! Map) return null;
    if (message['type'] != _openMessageType) return null;
    return parsePushNotificationId(message['notification_id']);
  }
}
