import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:smenka_mobile/core/network/api_response_interceptor.dart';
import 'package:smenka_mobile/data/api/local/auth_token_storage.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/auth/models/_models.dart';

/// Интерцептор авторизации.
/// - Добавляет Bearer token к каждому запросу
/// - При 401 пытается обновить токен и повторить запрос
/// - При неудачном обновлении переводит в состояние unauthenticated
///
/// Использует QueuedInterceptor чтобы при нескольких одновременных 401
/// только один запрос обновлял токен: следующие в очереди видят, что пара
/// уже новая, и повторяются без refresh.
///
/// Несколько вкладок web (checklist_notifications, ревью): токены лежат в
/// общем `localStorage`, а у каждой вкладки свой кэш [AuthTokenStorage].
/// Вкладка A ротирует refresh R1→R2, сервер отзывает R1; вкладка B с R1 в
/// памяти получила бы 401 на refresh и разлогинила бы все вкладки
/// (`clearTokens` чистит общее хранилище). Поэтому перед refresh, перед
/// разлогином и перед сохранением новой пары пара перечитывается из
/// хранилища ([AuthTokenStorage.reload]):
/// - пару уже обновили для того же пользователя — запрос повторяется с ней;
///   если и её access отклонён (истёк, пока лежал в хранилище), — один
///   refresh её refresh-токеном;
/// - в хранилище пара другого пользователя (выход и вход под другим
///   аккаунтом в другой вкладке; пользователь — `sub` JWT) — запрос не
///   повторяется, вкладка переходит в unauthenticated без `clearTokens`:
///   общее хранилище принадлежит той вкладке.
///
/// Сессия вкладки ([AuthTokenStorage.sessionGeneration]) запоминается в
/// каждом запросе: ответ запроса, ушедшего до выхода или входа, ни на что не
/// влияет. Если выход или вход случились, пока шёл refresh, полученная пара
/// не сохраняется (иначе вышедшая сессия воскресла бы в хранилище), а её
/// refresh отзывается.
///
/// Не больше одного refresh на запрос. Выход — только при окончательном
/// отказе сервера в refresh (401 `INVALID_TOKEN`). Если в хранилище всё ещё
/// тот же отклонённый refresh, выходит только эта вкладка
/// ([AuthTokenStorage.forgetSession]): другая могла одновременно ротировать
/// его успешно и вот-вот запишет новую пару. Пару, которую так никто и не
/// сменил, стирает отложенная проверка ([AuthTokenStorage.removeStalePair]).
/// Сеть, таймаут, 5xx (502 от Caddy на автодеплое), 429 — временный сбой:
/// токены не трогаем, исходный запрос завершается этой ошибкой, следующий
/// попробует снова.
///
/// Refresh и повтор идут через отдельные экземпляры `Dio` без этого
/// интерсептора. `QueuedInterceptor` обрабатывает ошибки строго по одной:
/// повтор через основной `Dio`, если он падает, ставит свою ошибку в ту же
/// очередь за текущей, а текущая ждёт повтор — дедлок, после которого
/// зависает каждый упавший запрос приложения (доказано
/// `test/core/network/auth_interceptor_real_dio_test.dart`).
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required AuthTokenStorage tokenStorage,
    required AuthStateNotifier authNotifier,
    required Dio dio,
    @visibleForTesting Dio? refreshDio,
    @visibleForTesting Dio? retryDio,
    @visibleForTesting Duration stalePairGrace = const Duration(seconds: 30),
  }) : _tokenStorage = tokenStorage,
       _authNotifier = authNotifier,
       _dio = dio,
       _refreshDioOverride = refreshDio,
       _retryDioOverride = retryDio,
       _stalePairGrace = stalePairGrace;

  final AuthTokenStorage _tokenStorage;
  final AuthStateNotifier _authNotifier;

  /// Основной `Dio`, к которому подключён интерсептор: источник базовых
  /// настроек и транспорта для [_refreshDio]/[_retryDio]. Запросы через него
  /// отсюда не отправляются.
  final Dio _dio;

  final Dio? _refreshDioOverride;
  final Dio? _retryDioOverride;

  /// Сколько ждать, прежде чем стереть из хранилища пару с отклонённым
  /// refresh: за это время другая вкладка, ротирующая тот же refresh, успеет
  /// записать новую пару (см. [_refreshAndRetry]).
  final Duration _stalePairGrace;

  /// `/auth/refresh`: без интерсепторов, конверт разворачивается вручную
  /// (см. [_refreshTokens]). Создаётся при первом refresh, когда настройки
  /// основного `Dio` уже заданы.
  late final Dio _refreshDio =
      _refreshDioOverride ??
      (Dio(
        BaseOptions(
          baseUrl: _dio.options.baseUrl,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      )..httpClientAdapter = _dio.httpClientAdapter);

  /// Повтор исходного запроса: те же настройки и транспорт, что у основного
  /// `Dio`, и то же разворачивание `{data}` — вызывающая сторона получает
  /// ответ в привычном виде. Ошибки повтора маппятся дальше по основной
  /// цепочке (`handler.next`), поэтому `ApiErrorInterceptor` здесь не нужен.
  late final Dio _retryDio =
      _retryDioOverride ??
      (Dio(_dio.options)
        ..httpClientAdapter = _dio.httpClientAdapter
        ..interceptors.add(ApiResponseInterceptor()));

  static const _retriedKey = '_retried';
  static const _sessionKey = '_authSession';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokenStorage.accessToken;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.extra[_sessionKey] = _tokenStorage.sessionGeneration;
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // Обрабатываем только 401
    if (err.response?.statusCode != 401) {
      return handler.next(err);
    }

    final options = err.requestOptions;
    // Не пытаемся обновить токен для auth-эндпоинтов (избегаем зацикливания)
    if (options.path.contains('/auth/')) {
      return handler.next(err);
    }

    // Не повторяем уже повторённый запрос
    if (options.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    // Тело-поток второй раз не прочитать — повтор невозможен.
    if (options.data is Stream) {
      return handler.next(err);
    }

    final generation = _tokenStorage.sessionGeneration;
    // Запрос ушёл до выхода или входа в этой вкладке: его сессии больше нет.
    if (options.extra[_sessionKey] case final int sent
        when sent != generation) {
      return handler.next(err);
    }

    // Запрос ушёл без токена: сессии у вкладки не было, повторять не с чем.
    final usedAccessToken = _bearerToken(options);
    if (usedAccessToken == null) {
      return handler.next(err);
    }

    // Пара могла обновиться, пока запрос был в пути: другой вкладкой или
    // предыдущим 401 из очереди этой вкладки. Тогда сначала повтор с ней —
    // старый refresh-токен сервер уже отозвал.
    if (!await _syncWithStorage(generation)) {
      return handler.next(err);
    }
    final storedAccessToken = _tokenStorage.accessToken;
    if (storedAccessToken != null && storedAccessToken != usedAccessToken) {
      try {
        return handler.resolve(await _fetchAgain(options, storedAccessToken));
      } on DioException catch (retryError) {
        // Сбой повтора — ошибка самого запроса, а не авторизации.
        if (retryError.response?.statusCode != 401) {
          return handler.next(retryError);
        }
      }
      // Access из хранилища тоже отклонён (истёк, пока там лежал): один
      // refresh её refresh-токеном.
      if (_tokenStorage.sessionGeneration != generation) {
        return handler.next(err);
      }
    }

    return _refreshAndRetry(err, handler, generation);
  }

  /// Ротирует пару refresh-токеном из кэша и повторяет запрос с новой.
  Future<void> _refreshAndRetry(
    DioException err,
    ErrorInterceptorHandler handler,
    int generation,
  ) async {
    final options = err.requestOptions;
    final refreshToken = _tokenStorage.refreshToken;
    if (refreshToken == null) {
      await _handleAuthFailure();
      return handler.next(err);
    }

    final (String, String) tokens;
    try {
      tokens = await _refreshTokens(refreshToken);
    } on DioException catch (refreshError) {
      if (!_isRefreshRejected(refreshError)) {
        // Временный сбой refresh: токены на месте, исходный запрос
        // завершается сетевой/серверной ошибкой refresh, а не 401 — иначе
        // UI принял бы её за потерю авторизации.
        return handler.next(refreshError.copyWith(requestOptions: options));
      }
      // Refresh отклонён. Прежде чем разлогинивать (а `clearTokens` на web
      // разлогинит все вкладки), сверяемся: возможно, другая вкладка
      // ротировала пару между нашим чтением и запросом.
      if (!await _syncWithStorage(generation)) {
        return handler.next(err);
      }
      final latestAccessToken = _tokenStorage.accessToken;
      if (_tokenStorage.refreshToken == refreshToken) {
        // В хранилище тот же отклонённый refresh. Его может прямо сейчас
        // ротировать другая вкладка: сервер принял её запрос раньше нашего,
        // а пару она ещё не записала. `clearTokens` стёр бы её будущую пару
        // и разлогинил бы обе вкладки, поэтому выходит только эта. Если пара
        // так и не сменится (refresh действительно отозван), её сотрёт
        // отложенная проверка.
        _tokenStorage.forgetSession();
        _authNotifier.setState(const AuthState.unauthenticated());
        _scheduleStalePairRemoval(
          accessToken: latestAccessToken,
          refreshToken: refreshToken,
        );
        return handler.next(err);
      }
      if (latestAccessToken != null) {
        return _retry(err, handler, latestAccessToken);
      }
      // Хранилище опустело: другая вкладка вышла.
      await _handleAuthFailure();
      return handler.next(err);
    } catch (invalidResponse) {
      // 200 без пары токенов — сбой сервера, а не отказ: без выхода.
      return handler.next(
        DioException(
          requestOptions: options,
          error: invalidResponse,
          message: 'Invalid refresh response',
        ),
      );
    }

    // Пока шёл refresh, сессия могла закончиться: выход или вход в этой
    // вкладке, вход под другим пользователем в другой. Сохранить пару —
    // воскресить вышедшую сессию, поэтому её refresh отзываем.
    if (!await _syncWithStorage(generation)) {
      await _revoke(tokens.$2);
      return handler.next(err);
    }
    if (_tokenStorage.refreshToken != refreshToken) {
      await _revoke(tokens.$2);
      final latestAccessToken = _tokenStorage.accessToken;
      if (latestAccessToken == null) {
        // Другая вкладка вышла, пока шёл refresh.
        await _handleAuthFailure();
        return handler.next(err);
      }
      // Другая вкладка того же пользователя сменила пару — берём её.
      return _retry(err, handler, latestAccessToken);
    }

    try {
      await _tokenStorage.saveTokens(
        accessToken: tokens.$1,
        refreshToken: tokens.$2,
      );
    } catch (_) {
      // Кэш уже держит новую пару, не записалось только хранилище, и до
      // следующей записи кэш — источник правды (см. AuthTokenStorage.reload).
      // Старый refresh сервер уже отозвал — продолжаем сессию с новой парой,
      // а не роняем `onError`: исключение из него оставило бы очередь
      // QueuedInterceptor без завершения.
    }
    // Пока пара записывалась, вкладка могла выйти или войти заново:
    // запрос прошлой сессии не повторяем, её refresh отзываем.
    if (_tokenStorage.sessionGeneration != generation) {
      await _revoke(tokens.$2);
      return handler.next(err);
    }
    return _retry(err, handler, tokens.$1);
  }

  /// Через [_stalePairGrace] стирает из хранилища пару с отклонённым
  /// [refreshToken], если её так никто и не сменил.
  void _scheduleStalePairRemoval({
    required String? accessToken,
    required String refreshToken,
  }) {
    unawaited(
      Future<void>.delayed(
        _stalePairGrace,
        () => _tokenStorage.removeStalePair(
          accessToken: accessToken,
          refreshToken: refreshToken,
        ),
      ).catchError((Object _) {}),
    );
  }

  /// Сверяет кэш с общим хранилищем. `false` — запрос надо завершить
  /// исходной ошибкой: сессию вкладки сменили выход или вход, либо в
  /// хранилище сессия другого пользователя (тогда вкладка её забывает).
  Future<bool> _syncWithStorage(int generation) async {
    final result = await _tokenStorage.reload();
    if (_tokenStorage.sessionGeneration != generation) return false;
    if (result == TokenReloadResult.foreignSession) {
      // Не `clearTokens`: общее хранилище принадлежит другой вкладке.
      _tokenStorage.forgetSession();
      _authNotifier.setState(const AuthState.unauthenticated());
      return false;
    }
    return true;
  }

  /// Окончательный отказ сервера в refresh: refresh-токен невалиден, истёк
  /// или отозван (`401 INVALID_TOKEN`, `../docs/ERROR_FORMAT.md`). Всё
  /// остальное — временный сбой.
  static bool _isRefreshRejected(DioException error) {
    final response = error.response;
    if (response == null) return false;
    if (response.statusCode == 401) return true;
    final body = response.data;
    return body is Map<String, dynamic> &&
        body['error'] is Map<String, dynamic> &&
        (body['error'] as Map<String, dynamic>)['code'] == 'INVALID_TOKEN';
  }

  /// Повторяет исходный запрос с [accessToken]. Сбой повтора — ошибка самого
  /// запроса, а не авторизации: она уходит дальше без разлогина.
  Future<void> _retry(
    DioException err,
    ErrorInterceptorHandler handler,
    String accessToken,
  ) async {
    try {
      handler.resolve(await _fetchAgain(err.requestOptions, accessToken));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// Отправляет запрос ещё раз с [accessToken] через [_retryDio].
  Future<Response<dynamic>> _fetchAgain(
    RequestOptions options,
    String accessToken,
  ) {
    options.headers['Authorization'] = 'Bearer $accessToken';
    options.extra[_retriedKey] = true;
    // Отправленная FormData уже finalized: второй раз её не отправить.
    if (options.data case final FormData form) {
      options.data = form.clone();
    }
    return _retryDio.fetch<dynamic>(options);
  }

  /// Отзывает refresh-токен пары, которую не стали сохранять. Сбой не
  /// важен: пара нигде не сохранена, а refresh истечёт сам.
  Future<void> _revoke(String refreshToken) async {
    try {
      await _refreshDio.post<dynamic>(
        '/auth/logout',
        data: {'refresh_token': refreshToken},
      );
    } catch (_) {}
  }

  /// Access-токен, с которым ушёл запрос (см. [onRequest]).
  static String? _bearerToken(RequestOptions options) {
    final header = options.headers['Authorization'];
    const prefix = 'Bearer ';
    if (header is String && header.startsWith(prefix)) {
      return header.substring(prefix.length);
    }
    return null;
  }

  /// Обновление токенов через отдельный Dio (без интерцепторов)
  Future<(String, String)> _refreshTokens(String refreshToken) async {
    final response = await _refreshDio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refresh_token': refreshToken},
    );

    // Вручную разворачиваем обёртку бекенда
    final data = response.data;
    final payload = data?['data'] as Map<String, dynamic>?;
    if (payload == null) throw Exception('Invalid refresh response');

    return (
      payload['access_token'] as String,
      payload['refresh_token'] as String,
    );
  }

  Future<void> _handleAuthFailure() async {
    try {
      await _tokenStorage.clearTokens();
    } catch (_) {
      // Кэш clearTokens обнуляет первым; сбой удаления из хранилища не
      // должен ни ронять `onError`, ни оставлять пользователя «вошедшим».
    }
    _authNotifier.setState(const AuthState.unauthenticated());
  }
}
