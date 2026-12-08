import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/core/utils/jwt_subject.dart';

/// Итог [AuthTokenStorage.reload].
enum TokenReloadResult {
  /// Кэш совпадает с хранилищем: пара та же, её ротировала другая вкладка
  /// того же пользователя или хранилище пусто (выход в другой вкладке).
  synced,

  /// Кэш оставлен как есть: хранилище не прочитать, оно отстаёт от кэша
  /// (пара этой вкладки не записалась) или кэш сменился, пока шло чтение.
  keptCache,

  /// В хранилище сессия другого пользователя (или токен без читаемого
  /// `sub`): кэш не тронут, решение — за вызывающей стороной.
  foreignSession,
}

/// Безопасное хранение токенов авторизации.
///
/// Токены (`access`/`refresh`) хранятся в [FlutterSecureStorage]
/// (Keychain на iOS, EncryptedSharedPreferences/Keystore на Android).
/// Для синхронного доступа из `AuthInterceptor`/репозиториев значения
/// держатся в in-memory кэше, который наполняется в [init] при старте
/// приложения и обновляется write-through при [saveTokens]/[clearTokens].
///
/// Совместимость со старыми билдами: при первом запуске новой версии
/// токены из открытого [SharedPreferences] однократно переносятся в
/// secure storage (см. [init]) — пользователь не разлогинивается.
class AuthTokenStorage {
  AuthTokenStorage({
    required SharedPreferences prefs,
    FlutterSecureStorage? secureStorage,
  }) : _prefs = prefs,
       // v10: дефолтные AndroidOptions используют собственный безопасный шифр
       // (AES-GCM); устаревший encryptedSharedPreferences не задаём.
       // iOS — Keychain по умолчанию.
       _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage;

  static const _accessTokenKey = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';

  String? _accessToken;
  String? _refreshToken;
  bool _initialized = false;

  /// Хранилище отстаёт от кэша: перенос legacy-токенов (см. [init]) или
  /// запись пары не удались. Перечитывать хранилище нельзя до следующей
  /// успешной записи — [reload] откатил бы кэш на пару, refresh которой
  /// сервер уже отозвал.
  bool _storageBehind = false;

  /// Растёт при каждом изменении кэша этой вкладкой: [reload] не
  /// перезаписывает кэш, если тот сменился, пока шло чтение.
  int _cacheVersion = 0;

  int _sessionGeneration = 0;

  /// Поколение сессии вкладки: растёт при входе ([beginSession]), выходе
  /// ([clearTokens]) и сбросе чужой сессии ([forgetSession]), но не при
  /// ротации ([saveTokens]). `AuthInterceptor` сверяет его, чтобы запрос или
  /// refresh прежней сессии не повлиял на новую.
  int get sessionGeneration => _sessionGeneration;

  /// Access token из кэша или null
  String? get accessToken => _accessToken;

  /// Refresh token из кэша или null
  String? get refreshToken => _refreshToken;

  /// Есть ли сохранённые токены
  bool get hasTokens => _accessToken != null && _refreshToken != null;

  /// Наполняет in-memory кэш из secure storage и выполняет одноразовую
  /// миграцию токенов из [SharedPreferences].
  ///
  /// Должен быть вызван при инициализации приложения **до** первого
  /// использования токенов (создание Dio, проверка авторизации). Идемпотентен.
  ///
  /// Никогда не бросает исключение: сбой secure storage (редкий отказ
  /// Keychain/Keystore) не должен ронять запуск приложения. При невозможности
  /// перенести токены сессия сохраняется (используется legacy-кэш), а
  /// плейнтекст в `SharedPreferences` остаётся — миграция повторится позже.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      _accessToken = await _secureStorage.read(key: _accessTokenKey);
      _refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    } catch (_) {
      _accessToken = null;
      _refreshToken = null;
    }

    // Токены уже в secure storage — открытый плейнтекст больше не нужен.
    if (_accessToken != null || _refreshToken != null) {
      await _removeLegacyTokens();
      return;
    }

    // Миграция: secure storage пуст. Если в старом SharedPreferences есть
    // валидная пара токенов — переносим её, иначе чистим возможный мусор.
    final legacyAccess = _prefs.getString(_accessTokenKey);
    final legacyRefresh = _prefs.getString(_refreshTokenKey);
    if (legacyAccess == null || legacyRefresh == null) {
      await _removeLegacyTokens();
      return;
    }

    try {
      await _secureStorage.write(key: _accessTokenKey, value: legacyAccess);
      await _secureStorage.write(key: _refreshTokenKey, value: legacyRefresh);
      _accessToken = legacyAccess;
      _refreshToken = legacyRefresh;
      // Плейнтекст вычищаем ТОЛЬКО после успешного переноса.
      await _removeLegacyTokens();
    } catch (_) {
      // Перенос не удался — НЕ теряем сессию: держим legacy-токены в кэше
      // на этот запуск и оставляем их в SharedPreferences для повторной
      // миграции при следующем старте.
      _accessToken = legacyAccess;
      _refreshToken = legacyRefresh;
      _storageBehind = true;
    }
  }

  /// Перечитывает пару токенов из secure storage в кэш.
  ///
  /// На web secure storage — общий для всех вкладок `localStorage`, а кэш у
  /// каждой вкладки свой. Другая вкладка могла уже ротировать refresh-токен
  /// (сервер отзывает старый), выйти из аккаунта или войти под другим
  /// пользователем — `AuthInterceptor` и выход сверяются с хранилищем. На
  /// native хранилище у приложения одно, перечитывание ничего не меняет.
  ///
  /// Пару другого пользователя ([TokenReloadResult.foreignSession]) в кэш не
  /// берёт: пользователь определяется по `sub` access-токена (см.
  /// [jwtSubject]), нечитаемый токен считается чужим. Вкладка без сессии
  /// чужую пару тоже не подхватывает.
  ///
  /// Никогда не бросает: сбой чтения оставляет кэш как есть.
  Future<TokenReloadResult> reload() async {
    if (_storageBehind) return TokenReloadResult.keptCache;
    final version = _cacheVersion;
    final String? accessToken;
    final String? refreshToken;
    try {
      accessToken = await _secureStorage.read(key: _accessTokenKey);
      refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    } catch (_) {
      // Лучше повторить запрос со старой парой, чем разлогинить из-за
      // разового отказа хранилища.
      return TokenReloadResult.keptCache;
    }
    if (_storageBehind || version != _cacheVersion) {
      return TokenReloadResult.keptCache;
    }
    if (accessToken != null &&
        accessToken != _accessToken &&
        !_sameUser(accessToken, _accessToken)) {
      return TokenReloadResult.foreignSession;
    }
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    return TokenReloadResult.synced;
  }

  static bool _sameUser(String accessToken, String? otherAccessToken) {
    if (otherAccessToken == null) return false;
    final subject = jwtSubject(accessToken);
    return subject != null && subject == jwtSubject(otherAccessToken);
  }

  /// Вход: новая сессия вкладки. В отличие от [saveTokens] (ротация той же
  /// сессии) сдвигает [sessionGeneration].
  Future<void> beginSession({
    required String accessToken,
    required String refreshToken,
  }) {
    _sessionGeneration++;
    return saveTokens(accessToken: accessToken, refreshToken: refreshToken);
  }

  /// Сохранить пару токенов (write-through: кэш + secure storage).
  ///
  /// Если запись не удалась, кэш остаётся источником правды до следующей
  /// успешной записи (см. [reload]); исключение пробрасывается.
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _cacheVersion++;
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _storageBehind = true;
    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
    await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
    // Пара записана в secure storage — дальше источник правды он.
    _storageBehind = false;
  }

  /// Выход: очистить токены (кэш + secure storage) и сдвинуть
  /// [sessionGeneration].
  Future<void> clearTokens() async {
    _sessionGeneration++;
    _cacheVersion++;
    _accessToken = null;
    _refreshToken = null;
    // Пока пара не удалена, хранилище держит вышедшую сессию — [reload] не
    // должен вернуть её в кэш.
    _storageBehind = true;
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    _storageBehind = false;
    // Защитно: на случай, если очистка случилась до миграции.
    await _removeLegacyTokens();
  }

  /// Забыть сессию только в этой вкладке: кэш пуст, общее хранилище не
  /// тронуто — в нём сессия другого пользователя из другой вкладки
  /// ([TokenReloadResult.foreignSession]), стирать её нельзя.
  void forgetSession() {
    _sessionGeneration++;
    _cacheVersion++;
    _accessToken = null;
    _refreshToken = null;
    _storageBehind = false;
  }

  Future<void> _removeLegacyTokens() async {
    if (_prefs.containsKey(_accessTokenKey)) {
      await _prefs.remove(_accessTokenKey);
    }
    if (_prefs.containsKey(_refreshTokenKey)) {
      await _prefs.remove(_refreshTokenKey);
    }
  }
}
