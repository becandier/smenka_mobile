import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/core/services/app_foreground.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';
import 'package:smenka_mobile/data/domain/auth/_auth.dart';
import 'package:smenka_mobile/data/domain/push/_push.dart';
import 'package:smenka_mobile/shared/push/cubit/push_state.dart';

/// Web push на этом устройстве — глобальный кубит уровня приложения (по
/// образцу `NotificationsCubit`/`PwaInstallCubit`, см. `lib/shared/`):
/// регистрация устройства, плашка на главной и переключатель в профиле
/// читают одно состояние.
///
/// Независим от других кубитов: [PushRepository], [PushDeviceStorage],
/// [AuthRepository] (состояние входа, пользователь сессии — `sub` JWT, конец
/// сессии в браузере), платформенные [WebPushPlatformApi] и
/// [AppForegroundSource]. На native ([WebPushPlatformApi.isWeb] = `false`)
/// остаётся в пустом состоянии.
class PushCubit extends Cubit<PushState> {
  PushCubit({
    required PushRepository repository,
    required PushDeviceStorage storage,
    required AuthRepository authRepository,
    required WebPushPlatformApi platform,
    AppForegroundSource? foreground,
    DateTime Function()? now,
    Duration browserTimeout = defaultBrowserTimeout,
    Duration tokenTimeout = defaultTokenTimeout,
    List<Duration> registrationRetryDelays = defaultRegistrationRetryDelays,
  }) : _repository = repository,
       _storage = storage,
       _authRepository = authRepository,
       _authNotifier = authRepository.authNotifier,
       _platform = platform,
       _now = now ?? DateTime.now,
       _browserTimeout = browserTimeout,
       _tokenTimeout = tokenTimeout,
       _retryDelays = registrationRetryDelays,
       super(const PushState()) {
    _init(foreground);
  }

  /// Клиентский код ошибки: браузер не выдал FCM-токен (FCM недоступен,
  /// сбой service worker, блокировка сети, не ответил за
  /// [defaultTokenTimeout]).
  static const tokenFailedCode = 'PUSH_TOKEN_FAILED';

  /// Клиентский код ошибки: выключение не дождалось идущей регистрации или
  /// блокировки push.
  static const busyCode = 'PUSH_BUSY';

  /// Сколько ждём браузер (`deleteToken`, прямую отписку, закрытие
  /// уведомлений) и захват блокировки при выключении; `getToken` —
  /// [defaultTokenTimeout]. Зависший FCM иначе держал бы Web Lock всех
  /// вкладок, а переключатель — в `isBusy`.
  static const defaultBrowserTimeout = Duration(seconds: 20);

  /// Потолок `getToken`. Первый вызов на свежем профиле ставит service worker
  /// и грузит скрипты gstatic — бывает дольше 20 с, а «Включить» не должно
  /// падать и проходить только на повторе. UI всё это время показывает
  /// загрузку (`isBusy`).
  static const defaultTokenTimeout = Duration(seconds: 60);

  /// Паузы перед повторами регистрации после временной ошибки
  /// `POST /push/devices`. Дальше — только при возврате во вкладку.
  static const defaultRegistrationRetryDelays = [
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
  ];

  /// Временные ошибки регистрации (повторяем): нет сети, необработанная
  /// ошибка бэкенда (500 `ERROR`), ответ прокси без конверта (502/503/504
  /// при выкатке → `UNKNOWN_ERROR`). Остальные коды — ответ на сам запрос
  /// (4xx), повтор его не изменит.
  static const _retryableCodes = {'UNKNOWN_ERROR', 'ERROR'};

  /// Устройства уже нет на сервере (`DELETE /push/devices/{id}`): для
  /// выключения это успех.
  static const deviceNotFoundCode = 'PUSH_DEVICE_NOT_FOUND';

  /// «Не сейчас» скрывает плашку на этот срок.
  static const bannerSnooze = Duration(days: 7);

  final PushRepository _repository;
  final PushDeviceStorage _storage;
  final AuthRepository _authRepository;
  final AuthStateNotifier _authNotifier;
  final WebPushPlatformApi _platform;
  final DateTime Function() _now;
  final Duration _browserTimeout;
  final Duration _tokenTimeout;

  /// Сколько `disable()` ждёт идущую регистрацию: `getToken` и
  /// `POST /push/devices`. Не меньше [_tokenTimeout], иначе выключение во
  /// время первой подписки отдавало бы `PUSH_BUSY`.
  Duration get _registrationWait => _tokenTimeout + _browserTimeout;
  final List<Duration> _retryDelays;

  /// Повтор регистрации после временной ошибки: таймер, номер следующей
  /// паузы и признак «последняя попытка упала временной ошибкой».
  Timer? _retryTimer;
  int _retryAttempt = 0;
  bool _retryPending = false;

  AppForegroundSource? _foreground;
  StreamSubscription<bool>? _foregroundSubscription;
  StreamSubscription<WebPushEvent>? _eventsSubscription;
  StreamSubscription<String?>? _sessionEndedSubscription;
  StreamSubscription<void>? _onlineSubscription;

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
    _sessionEndedSubscription = _authRepository.sessionEnded.listen(
      _onSessionEnded,
    );
    _onlineSubscription = _platform.online.listen((_) => _retryRevoke());

    final source = foreground ?? createAppForegroundSource();
    _foreground = source;
    _foregroundSubscription = source.changes.listen(_onForegroundChanged);

    _authNotifier.addListener(_onAuthChanged);
    _wasAuthenticated = _authNotifier.isAuthenticated;
    if (_wasAuthenticated) {
      _userId = _authRepository.currentUserId;
      _startBootstrap();
    } else {
      _retryRevoke();
    }
  }

  /// Вкладка без входа: если в браузере осталось устройство (сессия
  /// закончилась без приложения или отписка не удалась без сети) —
  /// отписываем. Запуск, возврат во вкладку и событие `online`: на iOS PWA
  /// при возврате из фона кубит не создаётся заново, а без повтора браузер
  /// на экране входа показывал бы push вышедшего.
  void _retryRevoke() {
    if (isClosed || _authNotifier.state is! AuthStateUnauthenticated) return;
    unawaited(_forgetDevice(null));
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
    _resetRetry();
    _userId = authenticated ? _authRepository.currentUserId : null;

    if (!authenticated) {
      // Устройство не трогаем: отписка — по концу сессии в браузере
      // ([_onSessionEnded]), а вкладка могла забыть только свою сессию.
      // Флаг «выключено» вышедшего остаётся в хранилище. Нажатие, которое
      // ещё не открыто, тоже остаётся: его откроют после входа (чужое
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
    _startBootstrap();
  }

  /// Сессия закончилась во всём браузере (`AuthRepository.sessionEnded`):
  /// явный выход, сбой refresh с очисткой хранилища, отложенная очистка
  /// мёртвой пары. Выход одной вкладки (`forgetSession`: проиграла гонку
  /// refresh или в хранилище чужая пара) сюда не приходит — устройство
  /// остаётся за живой сессией, а вошедший другой пользователь
  /// перерегистрирует его сам: сервер переносит токен.
  ///
  /// Блокировка выдаётся по очереди запроса, поэтому регистрация, которая
  /// уже идёт, сначала запишет устройство, а отписка затем его вычистит.
  void _onSessionEnded(String? userId) {
    if (isClosed) return;
    unawaited(_closeNotifications());
    unawaited(_forgetDevice(userId));
  }

  /// Шторка после выхода: уже показанные push вышедшего закрываются.
  Future<void> _closeNotifications() async {
    try {
      await _platform.closeNotifications().timeout(_browserTimeout);
    } on Object {
      // Не закрылись — их содержимое останется до нажатия или очистки.
    }
  }

  /// Отписывает браузер от push и стирает устройство локально: оно не должно
  /// остаться за вышедшим. Сервер отвязывает устройство по `push_token` из
  /// `POST /auth/logout`; если выход прошёл без него — удалит по
  /// `UNREGISTERED` при первой отправке. Следующий вход зарегистрирует
  /// устройство с новым токеном.
  ///
  /// Запись стирается только после успешного `deleteToken`. Без сети SDK
  /// бросает до снятия подписки (firebase-js-sdk 12.14:
  /// `revokeRegistrationInternal` → `requestDeleteToken`), поэтому подписку
  /// браузера снимаем напрямую — доставка прекращается сразу. Запись
  /// остаётся с владельцем и пометкой «нужна отписка»: токен в FCM удалит
  /// повтор — вкладка без входа ([_retryRevoke]) и вход ([_bootstrap]).
  ///
  /// Под блокировкой регистрации: устройство, записанное за другим
  /// пользователем, не трогаем.
  Future<void> _forgetDevice(String? departedUserId) async {
    try {
      await _platform.runExclusive(() async {
        await _storage.reload();
        if (!_storage.hasDevice) return;
        final owner = _storage.deviceUserId;
        if (owner != null &&
            departedUserId != null &&
            owner != departedUserId) {
          return;
        }
        // Владелец снова в сессии браузера (вошёл в другой вкладке) —
        // устройство его, отписывать нельзя.
        final liveUserId = await _authRepository.sharedSessionUserId();
        if (liveUserId != null && (owner == null || owner == liveUserId)) {
          return;
        }
        if (await _deleteToken()) {
          await _storage.clearDevice();
          return;
        }
        await _storage.markRevokePending();
        await _unsubscribePush();
      });
    } on Object {
      // Хранилище или блокировка недоступны — запись осталась, отписку
      // повторит следующий запуск или вход.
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
        isRegistered: _hasOwnDevice,
        isDisabledByUser: _storage.isDisabledFor(_userId),
        isBannerSnoozed: _isBannerSnoozed(),
      ),
    );
    // Отписка устройства прежней сессии не удалась (не было сети) — повтор
    // до регистрации: та получит уже новый токен.
    if (_storage.isRevokePending) {
      await _forgetDevice(_storage.deviceUserId);
      if (_isStale(session)) return;
    }
    if (state.canAutoRegister) {
      await _register(session);
      return;
    }
    // Устройство прежнего пользователя (сессию в браузере сменил вход), а
    // этот регистрироваться не будет (выключил push, сервер push выключил)
    // — иначе браузер получал бы push прежнего.
    final owner = _storage.deviceUserId;
    if (state.serverEnabled != null && owner != null && owner != _userId) {
      await _forgetDevice(owner);
    }
  }

  /// Устройство в хранилище записано за пользователем этой сессии (или
  /// владелец неизвестен).
  bool get _hasOwnDevice {
    final owner = _storage.deviceUserId;
    return _storage.deviceId != null && (owner == null || owner == _userId);
  }

  bool _isBannerSnoozed() {
    final until = _storage.bannerSnoozedUntil;
    return until != null && _now().isBefore(until);
  }

  /// Возврат во вкладку: разрешение могли выдать в настройках браузера —
  /// тогда регистрируем устройство сразу. Без входа — повтор отписки
  /// ([_retryRevoke]).
  void _onForegroundChanged(bool isForeground) {
    if (!isForeground || isClosed) return;
    if (!_authNotifier.isAuthenticated) {
      _retryRevoke();
      return;
    }
    // Конфиг не загрузился (сеть на старте) — пробуем снова: без него нет ни
    // регистрации, ни плашки, ни переключателя.
    if (state.serverEnabled == null) {
      _startBootstrap();
      return;
    }
    final permission = _platform.permission;
    final permissionChanged = permission != state.permission;
    final isBannerSnoozed = _isBannerSnoozed();
    if (permissionChanged || isBannerSnoozed != state.isBannerSnoozed) {
      emit(
        state.copyWith(
          permission: permission,
          isBannerSnoozed: isBannerSnoozed,
        ),
      );
    }
    // Разрешение отзывали и выдали снова — у браузера новая подписка, поэтому
    // регистрируем и при сохранённом устройстве. Прошлая регистрация упала
    // временной ошибкой — повтор сразу, не дожидаясь таймера.
    if ((permissionChanged || _retryPending) && state.canAutoRegister) {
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
      if (running != null) {
        final finished = await running
            .then((_) => true)
            .timeout(_registrationWait, onTimeout: () => false);
        if (!finished) return _busy;
      }
      if (_isStale(session)) return null;
      return await _runExclusiveOrBusy(() => _disableExclusive(session));
    } finally {
      if (!isClosed) emit(state.copyWith(isBusy: false));
    }
  }

  static const _busy = ApiException.server(
    message: 'Push занят другой операцией',
    code: busyCode,
  );

  /// [action] под блокировкой push, если её удалось получить за
  /// [_browserTimeout]; иначе [_busy], и [action] уже не выполнится. Каждый
  /// держатель блокировки ограничен таймаутами, но очередь из нескольких
  /// вкладок может ждать дольше, а переключатель не должен висеть.
  Future<ApiException?> _runExclusiveOrBusy(
    Future<ApiException?> Function() action,
  ) async {
    final acquired = Completer<void>();
    var abandoned = false;
    final result = _platform.runExclusive(() async {
      if (abandoned) return null;
      acquired.complete();
      return action();
    });
    final started =
        await Future.any([
          acquired.future.then((_) => true),
          result.then((_) => true),
        ]).timeout(
          _browserTimeout,
          onTimeout: () {
            if (acquired.isCompleted) return true;
            abandoned = true;
            return false;
          },
        );
    if (started) return result;
    result.ignore();
    return _busy;
  }

  Future<ApiException?> _disableExclusive(int session) async {
    // Устройство могли зарегистрировать заново в другой вкладке.
    await _storage.reload();
    if (_isStale(session) || !await _isSessionLive(session)) return null;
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
    await _deleteToken();
    await _storage.clearDevice();
    await _storage.setDisabledFor(_userId, disabled: true);
    _resetRetry();
    if (!_isStale(session)) {
      emit(state.copyWith(isRegistered: false, isDisabledByUser: true));
    }
    return null;
  }

  /// Подписка браузера снимается без FCM (см. [_forgetDevice]).
  Future<void> _unsubscribePush() async {
    try {
      await _platform.unsubscribePush().timeout(_browserTimeout);
    } on Object {
      // Подписка осталась: снимет повтор `deleteToken`.
    }
  }

  /// `deleteToken()` не дольше [_browserTimeout]; `true` — браузер отписан.
  Future<bool> _deleteToken() async {
    try {
      await _platform.deleteToken().timeout(_browserTimeout);
      return true;
    } on Object {
      return false;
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
    _retryTimer?.cancel();
    _retryTimer = null;
    final registration = _registerExclusive(session).then((error) {
      _onRegistrationResult(session, error);
      return error;
    });
    _registration = registration;
    _registrationSession = session;
    return registration.whenComplete(() {
      if (identical(_registration, registration)) _registration = null;
    });
  }

  Future<ApiException?> _registerExclusive(int session) async {
    final vapidKey = _vapidKey;
    final userId = _userId;
    if (vapidKey == null) return null;
    return _platform.runExclusive(() async {
      // Пока ждали блокировку, push могли выключить в другой вкладке.
      await _storage.reload();
      if (_isStale(session)) return null;
      if (_storage.isDisabledFor(userId)) {
        emit(
          state.copyWith(isDisabledByUser: true, isRegistered: _hasOwnDevice),
        );
        return null;
      }
      if (!await _isSessionLive(session)) return null;
      final String token;
      try {
        token = await _platform
            .getToken(vapidKey: vapidKey)
            .timeout(_tokenTimeout);
      } on Object catch (error) {
        return ApiException.server(
          message: error.toString(),
          code: tokenFailedCode,
        );
      }
      // getToken мог идти секунды — за это время в другой вкладке мог войти
      // другой пользователь.
      if (_isStale(session) || !await _isSessionLive(session)) return null;

      final result = await _repository.registerDevice(
        token: token,
        platform: PushDevicePlatform.web,
        userAgent: _platform.userAgent,
      );
      switch (result) {
        case TaskSuccess(:final data):
          // Записываем и после выхода вкладки: сервер устройство принял.
          // Кончилась сессия в браузере — отписка стоит в очереди блокировки
          // следом и вычистит его; вышла одна вкладка — устройство живо.
          await _saveDevice(id: data.id, token: token, userId: userId);
          if (!_isStale(session)) emit(state.copyWith(isRegistered: true));
          return null;
        case TaskFailure(:final error):
          return _isStale(session) ? null : error;
      }
    });
  }

  /// Временная ошибка `POST /push/devices` (сеть, 5xx) — повтор через
  /// [_retryDelays] и при возврате во вкладку; успех или ошибка запроса
  /// (4xx) повторы сбрасывают.
  void _onRegistrationResult(int session, ApiException? error) {
    if (_isStale(session)) return;
    final retryable =
        error != null &&
        (error is NetworkException || _retryableCodes.contains(error.code));
    if (!retryable) {
      _resetRetry();
      return;
    }
    _retryPending = true;
    if (_retryAttempt >= _retryDelays.length) return;
    final delay = _retryDelays[_retryAttempt++];
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (_isStale(session) || !state.canAutoRegister) return;
      unawaited(_register(session));
    });
  }

  void _resetRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempt = 0;
    _retryPending = false;
  }

  /// Сессия вкладки всё ещё та, что в общем хранилище
  /// (`AuthRepository.confirmSession`). Нет — вкладка устарела: в другой
  /// вкладке вышли или вошёл другой пользователь. Регистрация или удаление
  /// от её имени забрали бы подписку браузера у текущей сессии.
  Future<bool> _isSessionLive(int session) async {
    final live = await _authRepository.confirmSession();
    return live && !_isStale(session);
  }

  Future<void> _saveDevice({
    required String id,
    required String token,
    required String? userId,
  }) async {
    try {
      await _storage.saveDevice(id: id, token: token, userId: userId);
    } on Object {
      // Сервер устройство уже знает; без локальной записи его не удастся
      // выключить до следующего запуска, но push работает.
    }
  }

  @override
  Future<void> close() async {
    _resetRetry();
    if (_platform.isWeb) _authNotifier.removeListener(_onAuthChanged);
    _foreground?.dispose();
    await _foregroundSubscription?.cancel();
    await _eventsSubscription?.cancel();
    await _sessionEndedSubscription?.cancel();
    await _onlineSubscription?.cancel();
    return super.close();
  }
}
