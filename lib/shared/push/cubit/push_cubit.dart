import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/core/services/app_foreground.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/auth/models/_models.dart';
import 'package:smenka_mobile/data/domain/push/_push.dart';
import 'package:smenka_mobile/shared/push/cubit/push_state.dart';

/// Web push на этом устройстве — глобальный кубит уровня приложения (по
/// образцу `NotificationsCubit`/`PwaInstallCubit`, см. `lib/shared/`):
/// регистрация устройства, плашка на главной и переключатель в профиле
/// читают одно состояние.
///
/// Независим от других кубитов: [PushRepository], [PushDeviceStorage],
/// доменный [AuthStateNotifier] с пользователем сессии (`sub` JWT,
/// `AuthRepository.currentUserId`), платформенные [WebPushPlatformApi] и
/// [AppForegroundSource]. На native ([WebPushPlatformApi.isWeb] = `false`)
/// остаётся в пустом состоянии.
class PushCubit extends Cubit<PushState> {
  PushCubit({
    required PushRepository repository,
    required PushDeviceStorage storage,
    required AuthStateNotifier authNotifier,
    required String? Function() currentUserId,
    required WebPushPlatformApi platform,
    AppForegroundSource? foreground,
    DateTime Function()? now,
  }) : _repository = repository,
       _storage = storage,
       _authNotifier = authNotifier,
       _currentUserId = currentUserId,
       _platform = platform,
       _now = now ?? DateTime.now,
       super(const PushState()) {
    _init(foreground);
  }

  /// Клиентский код ошибки: браузер не выдал FCM-токен (FCM недоступен,
  /// сбой service worker, блокировка сети).
  static const tokenFailedCode = 'PUSH_TOKEN_FAILED';

  /// Устройства уже нет на сервере (`DELETE /push/devices/{id}`): для
  /// выключения это успех.
  static const deviceNotFoundCode = 'PUSH_DEVICE_NOT_FOUND';

  /// «Не сейчас» скрывает плашку на этот срок.
  static const bannerSnooze = Duration(days: 7);

  final PushRepository _repository;
  final PushDeviceStorage _storage;
  final AuthStateNotifier _authNotifier;
  final String? Function() _currentUserId;
  final WebPushPlatformApi _platform;
  final DateTime Function() _now;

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

  /// Пользователь сессии: флаг «выключено» и владелец устройства хранятся
  /// по нему.
  String? _userId;

  /// Идущая регистрация и её сессия: повторный вызов в той же сессии
  /// (возврат во вкладку, «Включить» во время автоматической регистрации)
  /// ждёт её же. Регистрация прошлой сессии новую не заменяет.
  Future<ApiException?>? _registration;
  int _registrationSession = -1;

  /// Идущая загрузка конфига и её сессия — по тому же правилу.
  Future<void>? _bootstrapping;
  int _bootstrapSession = -1;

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
    if (_wasAuthenticated) {
      _userId = _currentUserId();
      _startBootstrap();
    } else if (_authNotifier.state is AuthStateUnauthenticated) {
      // Выход случился без приложения (refresh истёк, пока оно было
      // закрыто) или очистка не завершилась.
      unawaited(_forgetDevice(null));
    }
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
    final departedUserId = _userId;
    _userId = authenticated ? _currentUserId() : null;

    if (!authenticated) {
      // Флаг «выключено» вышедшего остаётся в хранилище — состояние ждёт
      // следующего входа. Нажатие, которое ещё не открыто, тоже остаётся:
      // его откроют после входа (чужое уведомление приведёт в ленту).
      emit(
        state.copyWith(
          serverEnabled: null,
          isRegistered: false,
          isDisabledByUser: false,
        ),
      );
      unawaited(_forgetDevice(departedUserId));
      return;
    }
    _startBootstrap();
  }

  /// Любой выход — по кнопке, вынужденный (refresh отклонён) или без
  /// приложения — отписывает браузер от push и стирает устройство локально:
  /// оно не должно остаться за вышедшим. Сервер отвязывает устройство по
  /// `push_token` из `POST /auth/logout`; если выход прошёл без сервера,
  /// удалит его по `UNREGISTERED` при первой отправке. Следующий вход
  /// зарегистрирует устройство с новым токеном.
  ///
  /// Под блокировкой регистрации: устройство, которое другая вкладка уже
  /// записала за другим пользователем, не трогаем.
  Future<void> _forgetDevice(String? departedUserId) async {
    try {
      await _platform.runExclusive(() async {
        await _storage.reload();
        if (_storage.deviceId == null && _storage.token == null) return;
        final owner = _storage.deviceUserId;
        if (owner != null &&
            departedUserId != null &&
            owner != departedUserId) {
          return;
        }
        await _deleteTokenQuietly();
        await _storage.clearDevice();
      });
    } on Object {
      // Хранилище или блокировка недоступны — устройство вычистит
      // следующий выход.
    }
  }

  void _startBootstrap() {
    if (_bootstrapping != null && _bootstrapSession == _session) return;
    final bootstrapping = _bootstrap();
    _bootstrapping = bootstrapping;
    _bootstrapSession = _session;
    unawaited(
      bootstrapping.whenComplete(() {
        if (identical(_bootstrapping, bootstrapping)) _bootstrapping = null;
      }),
    );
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
        isDisabledByUser: _storage.isDisabledFor(_userId),
        isBannerSnoozed: _isBannerSnoozed(),
      ),
    );
    if (state.canAutoRegister) await _register(session);
  }

  bool _isBannerSnoozed() {
    final until = _storage.bannerSnoozedUntil;
    return until != null && _now().isBefore(until);
  }

  /// Возврат во вкладку: разрешение могли выдать в настройках браузера —
  /// тогда регистрируем устройство сразу.
  void _onForegroundChanged(bool isForeground) {
    if (!isForeground || isClosed || !_authNotifier.isAuthenticated) return;
    // Конфиг не загрузился (сеть на старте) — пробуем снова: без него нет ни
    // регистрации, ни плашки, ни переключателя.
    if (state.serverEnabled == null) {
      _startBootstrap();
      return;
    }
    final permission = _platform.permission;
    final permissionChanged = permission != state.permission;
    final isBannerSnoozed = _isBannerSnoozed();
    if (!permissionChanged && isBannerSnoozed == state.isBannerSnoozed) return;
    emit(
      state.copyWith(permission: permission, isBannerSnoozed: isBannerSnoozed),
    );
    // Разрешение отзывали и выдали снова — у браузера новая подписка, поэтому
    // регистрируем и при сохранённом устройстве.
    if (permissionChanged && state.canAutoRegister) {
      unawaited(_register(_session));
    }
  }

  /// «Включить» на плашке или в профиле. Вызывать прямо из обработчика
  /// нажатия: системный запрос разрешения уходит до первого `await`, иначе
  /// iOS его не покажет. Возвращает ошибку для сообщения пользователю;
  /// отказ в разрешении ошибкой не считается — его покажет состояние.
  Future<ApiException?> enable() async {
    if (state.isBusy || !state.isSupported || state.serverEnabled != true) {
      return null;
    }
    final permissionRequest = state.permission == WebPushPermission.granted
        ? null
        : _platform.requestPermission();
    final session = _session;
    emit(state.copyWith(isBusy: true));
    try {
      if (permissionRequest != null) {
        final permission = await permissionRequest;
        if (_isStale(session)) return null;
        emit(state.copyWith(permission: permission));
        if (permission != WebPushPermission.granted) return null;
      }
      await _storage.setDisabledFor(_userId, disabled: false);
      if (_isStale(session)) return null;
      emit(state.copyWith(isDisabledByUser: false));
      return await _register(session);
    } finally {
      if (!isClosed) emit(state.copyWith(isBusy: false));
    }
  }

  /// Выключение в профиле: `DELETE /push/devices/{id}`, `deleteToken()` и
  /// флаг «выключено пользователем» — пока он стоит, устройство не
  /// регистрируется при запуске. Флаг — у этого пользователя: другой
  /// аккаунт на том же устройстве получает push по умолчанию. При ошибке
  /// сети состояние не меняется (переключатель остаётся включённым) и
  /// возвращается ошибка.
  Future<ApiException?> disable() async {
    if (state.isBusy) return null;
    final session = _session;
    emit(state.copyWith(isBusy: true));
    try {
      // Регистрация, которая уже идёт, иначе записала бы устройство после
      // удаления.
      final running = _registration;
      if (running != null) await running;
      if (_isStale(session)) return null;
      return await _platform.runExclusive(() => _disableExclusive(session));
    } finally {
      if (!isClosed) emit(state.copyWith(isBusy: false));
    }
  }

  Future<ApiException?> _disableExclusive(int session) async {
    // Устройство могли зарегистрировать заново в другой вкладке.
    await _storage.reload();
    if (_isStale(session)) return null;
    final deviceId = _storage.deviceId;
    if (deviceId != null) {
      final result = await _repository.deleteDevice(deviceId);
      if (_isStale(session)) return null;
      if (result case TaskFailure(
        :final error,
      ) when error.code != deviceNotFoundCode) {
        return error;
      }
    }
    // Сервер устройство уже забыл и на этот токен не шлёт; не отписанная
    // подписка браузера обновится при следующем включении.
    await _deleteTokenQuietly();
    await _storage.clearDevice();
    await _storage.setDisabledFor(_userId, disabled: true);
    if (!_isStale(session)) {
      emit(state.copyWith(isRegistered: false, isDisabledByUser: true));
    }
    return null;
  }

  Future<void> _deleteTokenQuietly() async {
    try {
      await _platform.deleteToken();
    } on Object {
      // Отписка — страховка, её сбой ничего не ломает.
    }
  }

  /// «Не сейчас» на плашке: скрыть на [bannerSnooze] для всех вкладок.
  Future<void> snoozeBanner() async {
    emit(state.copyWith(isBannerSnoozed: true));
    try {
      await _storage.snoozeBanner(_now().add(bannerSnooze));
    } on Object {
      // Не записалось — плашка вернётся при следующем запуске.
    }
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
      // Пока ждали блокировку, push могли выключить в другой вкладке.
      await _storage.reload();
      if (_isStale(session)) return null;
      if (_storage.isDisabledFor(_userId)) {
        emit(
          state.copyWith(
            isDisabledByUser: true,
            isRegistered: _storage.deviceId != null,
          ),
        );
        return null;
      }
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
      if (session != _session && result.isSuccess) {
        // Вышли, пока шла запись: logout этого устройства ещё не знал и
        // push_token не передал. Отписка браузера — FCM ответит серверу
        // UNREGISTERED, и устройство вышедшего удалится.
        await _deleteTokenQuietly();
        return null;
      }
      if (_isStale(session)) return null;
      switch (result) {
        case TaskSuccess(:final data):
          try {
            await _storage.saveDevice(
              id: data.id,
              token: token,
              userId: _userId,
            );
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
