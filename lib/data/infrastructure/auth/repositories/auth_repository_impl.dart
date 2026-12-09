import 'dart:async';

import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/network/task_handler.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/core/utils/jwt_subject.dart';
import 'package:smenka_mobile/data/api/local/auth_token_storage.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';
import 'package:smenka_mobile/data/domain/auth/_auth.dart';
import 'package:smenka_mobile/data/infrastructure/auth/datasource/auth_datasource.dart';
import 'package:smenka_mobile/data/infrastructure/auth/datasource/dto/_dto.dart';
import 'package:smenka_mobile/data/infrastructure/auth/mappers/_mappers.dart';

/// Реализация репозитория авторизации с реактивным управлением состоянием.
/// Сохраняет токены при успешном входе, очищает при выходе,
/// уведомляет AuthStateNotifier об изменениях.
class AuthRepositoryImpl with TaskHandler implements AuthRepository {
  AuthRepositoryImpl({
    required AuthDataSource dataSource,
    required AuthTokenStorage tokenStorage,
    required AuthStateNotifier authNotifier,
    required PushDeviceStorage pushDeviceStorage,
    required WebPushPlatformApi pushPlatform,
    Duration pushTokenWait = defaultPushTokenWait,
  }) : _dataSource = dataSource,
       _tokenStorage = tokenStorage,
       _authNotifier = authNotifier,
       _pushDeviceStorage = pushDeviceStorage,
       _pushPlatform = pushPlatform,
       _pushTokenWait = pushTokenWait;

  /// Сколько выход ждёт регистрацию push-устройства, которая уже идёт.
  static const defaultPushTokenWait = Duration(seconds: 2);

  final AuthDataSource _dataSource;
  final AuthTokenStorage _tokenStorage;
  final AuthStateNotifier _authNotifier;

  /// Устройство web push (`web_push`): его токен уходит в `POST /auth/logout`.
  final PushDeviceStorage _pushDeviceStorage;

  /// Блокировка регистрации push-устройства (`web_push`).
  final WebPushPlatformApi _pushPlatform;
  final Duration _pushTokenWait;

  @override
  AuthStateNotifier get authNotifier => _authNotifier;

  @override
  Stream<String?> get sessionEnded => _tokenStorage.sessionEnded;

  @override
  Future<String?> sharedSessionUserId() => _tokenStorage.readStoredSubject();

  @override
  Future<bool> confirmSession() async {
    final generation = _tokenStorage.sessionGeneration;
    final reload = await _tokenStorage.reload();
    // Пока читали, сессию сменили выход или вход этой вкладки.
    if (_tokenStorage.sessionGeneration != generation) return false;
    var live =
        reload != TokenReloadResult.foreignSession && _tokenStorage.hasTokens;
    if (live && reload == TokenReloadResult.keptCache) {
      // Кэш вкладки не сверился: в хранилище может лежать недописанная пара
      // другого пользователя (access уже записан, refresh ещё нет). Сверяем
      // пользователя напрямую.
      final String? storedUserId;
      try {
        storedUserId = await _tokenStorage.readStoredSubject();
      } on Object {
        // Подтвердить нельзя, но и выходить из-за разового сбоя хранилища
        // не стоит.
        return false;
      }
      if (_tokenStorage.sessionGeneration != generation) return false;
      live = storedUserId != null && storedUserId == currentUserId;
    }
    if (live) return true;
    // Не clearTokens: общее хранилище — уже чужое или пустое.
    _tokenStorage.forgetSession();
    _authNotifier.setState(const AuthState.unauthenticated());
    return false;
  }

  @override
  String? get currentUserId {
    final accessToken = _tokenStorage.accessToken;
    return accessToken == null ? null : jwtSubject(accessToken);
  }

  @override
  Future<void> checkAuthStatus() async {
    if (_tokenStorage.hasTokens) {
      _authNotifier.setState(const AuthState.authenticated());
    } else {
      _authNotifier.setState(const AuthState.unauthenticated());
    }
  }

  @override
  Future<Task<RegisterResult>> register({
    required String email,
    required String password,
    required String name,
  }) {
    return execute(() async {
      final dto = await _dataSource.register(
        email: email,
        password: password,
        name: name,
      );
      return dto.toDomain();
    });
  }

  @override
  Future<Task<AuthToken>> verify({
    required String email,
    required String code,
  }) {
    return _authenticateAndPersist(
      () => _dataSource.verify(email: email, code: code),
    );
  }

  @override
  Future<Task<void>> resendCode({required String email}) {
    return executeVoid(() => _dataSource.resendCode(email: email));
  }

  @override
  Future<Task<AuthToken>> login({
    required String login,
    required String password,
  }) {
    return _authenticateAndPersist(
      () => _dataSource.login(login: login, password: password),
    );
  }

  @override
  Future<Task<OAuthConfig>> getOAuthConfig({required String clientType}) {
    return execute(() async {
      final dto = await _dataSource.getOAuthConfig(clientType: clientType);
      return dto.toDomain();
    });
  }

  @override
  Future<Task<AuthToken>> loginWithGoogle({
    required String idToken,
    required String clientType,
  }) {
    return _authenticateAndPersist(
      () =>
          _dataSource.loginWithGoogle(idToken: idToken, clientType: clientType),
    );
  }

  @override
  Future<Task<AuthToken>> loginWithApple({
    required String identityToken,
    required String clientType,
    String? email,
    String? name,
  }) {
    return _authenticateAndPersist(
      () => _dataSource.loginWithApple(
        identityToken: identityToken,
        clientType: clientType,
        email: email,
        name: name,
      ),
    );
  }

  /// Общий паттерн для login/verify/OAuth: получить токены, сохранить их и
  /// пометить пользователя авторизованным
  Future<Task<AuthToken>> _authenticateAndPersist(
    Future<AuthTokenDto> Function() request,
  ) {
    return execute(() async {
      final dto = await request();
      final token = dto.toDomain();
      await _tokenStorage.beginSession(
        accessToken: token.accessToken,
        refreshToken: token.refreshToken,
      );
      _authNotifier.setState(const AuthState.authenticated());
      return token;
    });
  }

  @override
  Future<Task<AuthToken>> refresh({required String refreshToken}) {
    return execute(() async {
      final dto = await _dataSource.refresh(refreshToken: refreshToken);
      final token = dto.toDomain();
      await _tokenStorage.saveTokens(
        accessToken: token.accessToken,
        refreshToken: token.refreshToken,
      );
      return token;
    });
  }

  /// Выход: сессия завершается локально сразу, refresh отзывается на
  /// сервере после.
  ///
  /// На web кэш вкладки мог отстать от общего хранилища: другая вкладка
  /// ротировала пару (тогда отзывать надо её refresh, старый сервер уже
  /// отозвал) или вошла под другим пользователем (тогда хранилище — её:
  /// вкладка забывает свою сессию без `clearTokens`, иначе выход отсюда
  /// разлогинил бы чужой аккаунт). Локальная очистка идёт до сетевого
  /// запроса: refresh, который `AuthInterceptor` сейчас ведёт, увидит смену
  /// сессии и не сохранит новую пару. Если она уже пишется, `clearTokens`
  /// удалит ключи после записи, а пользователь выходит, не дожидаясь её.
  @override
  Future<Task<void>> logout() async {
    // Пока сессия жива: регистрация устройства, которая уже идёт, успеет
    // записать токен, и сервер отвяжет устройство по нему.
    final pushToken = await _readPushTokenForLogout();
    final reload = await _tokenStorage.reload();
    final refreshToken = _tokenStorage.refreshToken;
    final foreignSession = reload == TokenReloadResult.foreignSession;
    final Future<void> clearing;
    if (foreignSession) {
      _tokenStorage.forgetSession();
      clearing = Future<void>.value();
    } else {
      clearing = _tokenStorage.clearTokens();
    }
    _authNotifier.setState(const AuthState.unauthenticated());
    try {
      await clearing;
    } catch (_) {
      // Кэш уже пуст, а пару, которую не удалось стереть из хранилища,
      // reload в эту вкладку не вернёт (см. AuthTokenStorage.reload).
    }
    if (refreshToken != null) {
      try {
        await _dataSource.logout(
          refreshToken: refreshToken,
          // Чужая сессия в хранилище — и устройство теперь её.
          pushToken: foreignSession ? null : pushToken,
        );
      } catch (_) {
        // Серверный logout может упасть — локально сессия уже закрыта
      }
    }
    return const Task.success(null);
  }

  /// FCM-токен устройства для `POST /auth/logout`. Читается под
  /// блокировкой регистрации: если регистрация уже идёт (в этой или другой
  /// вкладке), выход ждёт её не дольше [_pushTokenWait]. Не дождался или
  /// устройства нет — без `push_token`: по концу сессии в браузере
  /// ([sessionEnded]) `PushCubit` всё равно отпишет браузер, и сервер удалит
  /// устройство по `UNREGISTERED`.
  ///
  /// Устройство, записанное за другим пользователем (вошёл в другой
  /// вкладке), не наше — его токен не передаём.
  Future<String?> _readPushTokenForLogout() async {
    final storage = _pushDeviceStorage;
    final userId = currentUserId;
    String? ownToken() {
      final owner = storage.deviceUserId;
      return owner == null || owner == userId ? storage.token : null;
    }

    try {
      return await _pushPlatform
          .runExclusive(() async {
            await storage.reload();
            return ownToken();
          })
          .timeout(_pushTokenWait, onTimeout: ownToken);
    } catch (_) {
      // Сбой localStorage или блокировки не отменяет выход.
      return null;
    }
  }
}
