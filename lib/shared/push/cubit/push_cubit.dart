import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/core/services/app_foreground.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/push/_push.dart';
import 'package:smenka_mobile/shared/push/cubit/push_state.dart';

/// Web push на этом устройстве — глобальный кубит уровня приложения (по
/// образцу `NotificationsCubit`/`PwaInstallCubit`, см. `lib/shared/`):
/// регистрация устройства, плашка на главной и переключатель в профиле
/// читают одно состояние.
///
/// Независим от других кубитов: [PushRepository], [PushDeviceStorage],
/// доменный [AuthStateNotifier], платформенные [WebPushPlatformApi] и
/// [AppForegroundSource]. На native ([WebPushPlatformApi.isWeb] = `false`)
/// остаётся в пустом состоянии.
class PushCubit extends Cubit<PushState> {
  PushCubit({
    required PushRepository repository,
    required PushDeviceStorage storage,
    required AuthStateNotifier authNotifier,
    required WebPushPlatformApi platform,
    AppForegroundSource? foreground,
  }) : _repository = repository,
       _storage = storage,
       _authNotifier = authNotifier,
       _platform = platform,
       super(const PushState()) {
    _init(foreground);
  }

  /// Клиентский код ошибки: браузер не выдал FCM-токен (FCM недоступен,
  /// сбой service worker, блокировка сети).
  static const tokenFailedCode = 'PUSH_TOKEN_FAILED';

  final PushRepository _repository;
  final PushDeviceStorage _storage;
  final AuthStateNotifier _authNotifier;
  final WebPushPlatformApi _platform;

  AppForegroundSource? _foreground;
  StreamSubscription<bool>? _foregroundSubscription;
  StreamSubscription<WebPushEvent>? _eventsSubscription;

  /// Номер последнего запроса открыть уведомление.
  int _openSequence = 0;

  /// VAPID-ключ из `GET /push/config` текущей сессии.
  String? _vapidKey;

  /// Сессия входа: растёт при входе и выходе. Результаты, начатые в прошлой
  /// сессии, не применяются — устройство не запишется за вышедшего.
  int _session = 0;
  bool _wasAuthenticated = false;

  /// Идущая регистрация и её сессия: повторный вызов в той же сессии
  /// (возврат во вкладку, «Включить» во время автоматической регистрации)
  /// ждёт её же. Регистрация прошлой сессии новую не заменяет.
  Future<ApiException?>? _registration;
  int _registrationSession = -1;

  void _init(AppForegroundSource? foreground) {
    if (!_platform.isWeb) return;

    final launchNotificationId = _platform.takeLaunchNotificationId();
    emit(
      state.copyWith(
        isWeb: true,
        isIos: _platform.isIos,
        isStandalone: _platform.isStandalone,
        permission: _platform.permission,
        pendingOpen: launchNotificationId == null
            ? null
            : _openRequest(launchNotificationId),
      ),
    );
    _eventsSubscription = _platform.events.listen(_onEvent);

    final source = foreground ?? createAppForegroundSource();
    _foreground = source;
    _foregroundSubscription = source.changes.listen(_onForegroundChanged);

    _authNotifier.addListener(_onAuthChanged);
    _wasAuthenticated = _authNotifier.isAuthenticated;
    if (_wasAuthenticated) unawaited(_bootstrap());
  }

  bool _isStale(int session) => isClosed || session != _session;

  PushOpenRequest _openRequest(String notificationId) => PushOpenRequest(
    notificationId: notificationId,
    sequence: ++_openSequence,
  );

  void _onEvent(WebPushEvent event) {
    if (isClosed) return;
    switch (event) {
      case WebPushOpened(:final notificationId):
        emit(state.copyWith(pendingOpen: _openRequest(notificationId)));
      case WebPushReceived():
        // Счётчик обновляет NotificationsCubit по тому же событию.
        break;
    }
  }

  /// Шелл забирает запрос, чтобы открыть его ровно один раз. `false` —
  /// запрос уже забран или его сменил более новый.
  bool consumePendingOpen(PushOpenRequest request) {
    if (state.pendingOpen != request) return false;
    emit(state.copyWith(pendingOpen: null));
    return true;
  }

  void _onAuthChanged() {
    if (isClosed) return;
    final authenticated = _authNotifier.isAuthenticated;
    if (authenticated == _wasAuthenticated) return;
    _wasAuthenticated = authenticated;
    _session++;
    _vapidKey = null;

    if (!authenticated) {
      // Устройство вышедшего отвязано в AuthRepositoryImpl.logout. Нажатие,
      // которое ещё не открыто, остаётся: его откроют после входа (чужое
      // уведомление приведёт в ленту).
      emit(
        state.copyWith(
          serverEnabled: null,
          isRegistered: false,
          isDisabledByUser: false,
        ),
      );
      return;
    }
    unawaited(_bootstrap());
  }

  /// После входа и при запуске: конфиг сервера, поддержка браузера и
  /// регистрация, если разрешение уже есть. Повторяется на каждый запуск —
  /// так сервер узнаёт о сменившемся токене (на web у FCM нет
  /// `onTokenRefresh`), а `last_seen_at` устройства остаётся свежим.
  Future<void> _bootstrap() async {
    final session = _session;
    final supported = _platform.isSupported();
    final config = await _repository.getConfig();
    final isSupported = await supported;
    // Устройство могли зарегистрировать или выключить в другой вкладке.
    await _storage.reload();
    if (_isStale(session)) return;

    final vapidKey = config.dataOrNull?.vapidKey;
    _vapidKey = vapidKey;
    emit(
      state.copyWith(
        isSupported: isSupported,
        serverEnabled: config.isSuccess ? vapidKey != null : null,
        permission: _platform.permission,
        isRegistered: _storage.deviceId != null,
        isDisabledByUser: _storage.isDisabledByUser,
      ),
    );
    if (state.canAutoRegister) await _register(session);
  }

  /// Возврат во вкладку: разрешение могли выдать в настройках браузера —
  /// тогда регистрируем устройство сразу.
  void _onForegroundChanged(bool isForeground) {
    if (!isForeground || isClosed || !_authNotifier.isAuthenticated) return;
    final permission = _platform.permission;
    if (permission == state.permission) return;
    emit(state.copyWith(permission: permission));
    if (state.canAutoRegister) unawaited(_register(_session));
  }

  /// `getToken` → `POST /push/devices` → id и токен локально. Две вкладки не
  /// регистрируются одновременно ([WebPushPlatformApi.runExclusive]), и
  /// вторая получает уже сохранённый SDK токен: сервер идемпотентен по нему.
  Future<ApiException?> _register(int session) {
    final running = _registration;
    if (running != null && _registrationSession == session) return running;
    final registration = _registerExclusive(session);
    _registration = registration;
    _registrationSession = session;
    return registration.whenComplete(() {
      if (identical(_registration, registration)) _registration = null;
    });
  }

  Future<ApiException?> _registerExclusive(int session) async {
    final vapidKey = _vapidKey;
    if (vapidKey == null) return null;
    return _platform.runExclusive(() async {
      final String token;
      try {
        token = await _platform.getToken(vapidKey: vapidKey);
      } on Object catch (error) {
        return ApiException.server(
          message: error.toString(),
          code: tokenFailedCode,
        );
      }
      if (_isStale(session)) return null;

      final result = await _repository.registerDevice(
        token: token,
        platform: PushDevicePlatform.web,
        userAgent: _platform.userAgent,
      );
      if (_isStale(session)) return null;
      switch (result) {
        case TaskSuccess(:final data):
          try {
            await _storage.saveDevice(id: data.id, token: token);
          } on Object {
            // Сервер устройство уже знает; без локальной записи его не
            // удастся выключить до следующего запуска, но push работает.
          }
          if (!_isStale(session)) emit(state.copyWith(isRegistered: true));
          return null;
        case TaskFailure(:final error):
          return error;
      }
    });
  }

  @override
  Future<void> close() async {
    if (_platform.isWeb) _authNotifier.removeListener(_onAuthChanged);
    _foreground?.dispose();
    await _foregroundSubscription?.cancel();
    await _eventsSubscription?.cancel();
    return super.close();
  }
}
