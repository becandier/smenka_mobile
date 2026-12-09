import 'dart:async';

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

  /// Хвост очереди записей и удалений пары в secure storage ([_enqueue]).
  ///
  /// Мутации идут строго по одной: на web `write` асинхронный (ключ и
  /// шифрование, затем `setItem`), а `delete` — синхронный `removeItem`.
  /// Без очереди выход посреди записи ротированной пары стирал ключи раньше,
  /// чем запись их дописывала, — пара оставалась в `localStorage`, и после
  /// перезагрузки пользователь снова «входил».
  Future<void> _pendingWrite = Future<void>.value();

  /// Мутаций в очереди: пока они идут, хранилище не отражает кэш.
  int _pendingMutations = 0;

  /// Растёт при каждом изменении кэша этой вкладкой: [reload] не
  /// перезаписывает кэш, если тот сменился, пока шло чтение.
  int _cacheVersion = 0;

  int _sessionGeneration = 0;

  final StreamController<String?> _sessionEnded =
      StreamController<String?>.broadcast();

  /// Сессия закончилась во всём браузере — пара стёрта из общего хранилища:
  /// [clearTokens] (выход, сбой refresh) или [removeStalePair] (отложенная
  /// очистка мёртвой пары). Значение — `sub` стёртой сессии, `null` — не
  /// разобрать. [forgetSession] (сессию забыла только эта вкладка) событий
  /// не шлёт: в хранилище живая пара другой вкладки или чужая сессия.
  Stream<String?> get sessionEnded => _sessionEnded.stream;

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
  /// берёт: `sub` (см. [jwtSubject]) и access-, и refresh-токена должен
  /// совпасть с `sub` access-токена из кэша, нечитаемый токен считается
  /// чужим. Вкладка без сессии чужую пару тоже не подхватывает. Хранилище без
  /// access считается пустым; access без refresh — пара как раз пишется
  /// (вход в другой вкладке), кэш остаётся.
  ///
  /// Никогда не бросает: сбой чтения оставляет кэш как есть.
  Future<TokenReloadResult> reload() async {
    if (_storageBehind || _pendingMutations > 0) {
      return TokenReloadResult.keptCache;
    }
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
    if (_storageBehind || _pendingMutations > 0 || version != _cacheVersion) {
      return TokenReloadResult.keptCache;
    }
    if (accessToken == null) {
      // Хранилище пусто или другая вкладка как раз его стирает (выход).
      _accessToken = null;
      _refreshToken = null;
      return TokenReloadResult.synced;
    }
    if (refreshToken == null) return TokenReloadResult.keptCache;
    if ((accessToken != _accessToken && !_isSessionUser(accessToken)) ||
        (refreshToken != _refreshToken && !_isSessionUser(refreshToken))) {
      return TokenReloadResult.foreignSession;
    }
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    return TokenReloadResult.synced;
  }

  /// `sub` сессии в общем хранилище прямо сейчас (на web — `localStorage`
  /// всех вкладок); `null` — сессии нет. Сначала дожидается своих мутаций в
  /// очереди: выход этой вкладки к ответу уже стёр пару. Кэш не меняет, сбой
  /// чтения пробрасывает.
  Future<String?> readStoredSubject() async {
    await _pendingWrite;
    final accessToken = await _secureStorage.read(key: _accessTokenKey);
    return accessToken == null ? null : jwtSubject(accessToken);
  }

  /// [token] выдан пользователю сессии вкладки: `sub` как у access из кэша.
  bool _isSessionUser(String token) {
    final sessionAccessToken = _accessToken;
    if (sessionAccessToken == null) return false;
    final subject = jwtSubject(token);
    return subject != null && subject == jwtSubject(sessionAccessToken);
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

  /// Сохранить пару токенов (write-through: кэш сразу, secure storage — в
  /// очереди за идущими мутациями).
  ///
  /// Если запись не удалась, кэш остаётся источником правды до следующей
  /// успешной записи (см. [reload]); исключение пробрасывается.
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) {
    _cacheVersion++;
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    return _enqueue(() async {
      await _secureStorage.write(key: _accessTokenKey, value: accessToken);
      await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
    });
  }

  /// Выход: кэш чистится и [sessionGeneration] сдвигается сразу, ключи
  /// удаляются из secure storage после идущей записи.
  Future<void> clearTokens() {
    final accessToken = _accessToken;
    _sessionEnded.add(accessToken == null ? null : jwtSubject(accessToken));
    _sessionGeneration++;
    _cacheVersion++;
    _accessToken = null;
    _refreshToken = null;
    return _enqueue(() async {
      await _secureStorage.delete(key: _accessTokenKey);
      await _secureStorage.delete(key: _refreshTokenKey);
      // Защитно: на случай, если очистка случилась до миграции.
      await _removeLegacyTokens();
    });
  }

  /// Забыть сессию только в этой вкладке: кэш пуст, общее хранилище не
  /// тронуто — в нём сессия другого пользователя из другой вкладки
  /// ([TokenReloadResult.foreignSession]) или пара, которую другая вкладка
  /// сейчас ротирует. Стирать её нельзя.
  void forgetSession() {
    _sessionGeneration++;
    _cacheVersion++;
    _accessToken = null;
    _refreshToken = null;
    _storageBehind = false;
  }

  /// Стирает из secure storage пару с отклонённым сервером [refreshToken],
  /// если она всё ещё там. Пару, которую за это время записала другая
  /// вкладка или новый вход, не трогает. Кэш не меняет.
  Future<void> removeStalePair({
    required String? accessToken,
    required String refreshToken,
  }) {
    return _enqueue(tracksCache: false, () async {
      final storedAccessToken = await _secureStorage.read(key: _accessTokenKey);
      final storedRefreshToken = await _secureStorage.read(
        key: _refreshTokenKey,
      );
      if (storedAccessToken != accessToken ||
          storedRefreshToken != refreshToken) {
        return;
      }
      await _secureStorage.delete(key: _accessTokenKey);
      await _secureStorage.delete(key: _refreshTokenKey);
      _sessionEnded.add(jwtSubject(refreshToken));
    });
  }

  /// Ставит [mutation] secure storage в очередь за идущими. [tracksCache] —
  /// мутация записывает состояние кэша: её исход решает, отстаёт ли
  /// хранилище от кэша ([_storageBehind]).
  Future<void> _enqueue(
    Future<void> Function() mutation, {
    bool tracksCache = true,
  }) {
    _pendingMutations++;
    final completion = _pendingWrite.then((_) async {
      try {
        await mutation();
        if (tracksCache) _storageBehind = false;
      } catch (_) {
        if (tracksCache) _storageBehind = true;
        rethrow;
      } finally {
        _pendingMutations--;
      }
    });
    _pendingWrite = completion.then<void>((_) {}, onError: (Object _) {});
    return completion;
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
