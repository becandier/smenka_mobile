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
/// (`clearTokens` чистит общее хранилище). Поэтому перед refresh и перед
/// разлогином пара перечитывается из хранилища ([AuthTokenStorage.reload]):
/// если её уже обновили, запрос повторяется с сохранённым access без
/// ротации и без выхода.
///
/// Выход — только при окончательном отказе сервера в refresh (401
/// `INVALID_TOKEN`). Сеть, таймаут, 5xx (502 от Caddy на автодеплое), 429 —
/// временный сбой: токены не трогаем, исходный запрос завершается этой
/// ошибкой, следующий попробует снова.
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
  }) : _tokenStorage = tokenStorage,
       _authNotifier = authNotifier,
       _dio = dio,
       _refreshDioOverride = refreshDio,
       _retryDioOverride = retryDio;

  final AuthTokenStorage _tokenStorage;
  final AuthStateNotifier _authNotifier;

  /// Основной `Dio`, к которому подключён интерсептор: источник базовых
  /// настроек и транспорта для [_refreshDio]/[_retryDio]. Запросы через него
  /// отсюда не отправляются.
  final Dio _dio;

  final Dio? _refreshDioOverride;
  final Dio? _retryDioOverride;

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

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokenStorage.accessToken;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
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

    // Не пытаемся обновить токен для auth-эндпоинтов (избегаем зацикливания)
    if (err.requestOptions.path.contains('/auth/')) {
      return handler.next(err);
    }

    // Не повторяем уже повторённый запрос
    if (err.requestOptions.extra['_retried'] == true) {
      return handler.next(err);
    }

    // Пара могла обновиться, пока запрос был в пути: другой вкладкой или
    // предыдущим 401 из очереди этой вкладки. Тогда refresh не нужен —
    // старый refresh-токен сервер уже отозвал.
    final usedAccessToken = _bearerToken(err.requestOptions);
    await _tokenStorage.reload();
    final storedAccessToken = _tokenStorage.accessToken;
    if (storedAccessToken != null && storedAccessToken != usedAccessToken) {
      return _retry(err, handler, storedAccessToken);
    }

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
        return handler.next(
          refreshError.copyWith(requestOptions: err.requestOptions),
        );
      }
      // Refresh отклонён. Прежде чем разлогинивать (а `clearTokens` на web
      // разлогинит все вкладки), сверяемся: возможно, другая вкладка
      // ротировала пару между нашим чтением и запросом.
      await _tokenStorage.reload();
      final latestAccessToken = _tokenStorage.accessToken;
      if (_tokenStorage.refreshToken != refreshToken &&
          latestAccessToken != null) {
        return _retry(err, handler, latestAccessToken);
      }
      await _handleAuthFailure();
      return handler.next(err);
    } catch (invalidResponse) {
      // 200 без пары токенов — сбой сервера, а не отказ: без выхода.
      return handler.next(
        DioException(
          requestOptions: err.requestOptions,
          error: invalidResponse,
          message: 'Invalid refresh response',
        ),
      );
    }

    try {
      await _tokenStorage.saveTokens(
        accessToken: tokens.$1,
        refreshToken: tokens.$2,
      );
    } catch (_) {
      // Кэш уже держит новую пару (saveTokens пишет его первым), не
      // записалось только хранилище. Старый refresh сервер уже отозвал —
      // продолжаем сессию с новой парой, а не роняем `onError`: исключение
      // из него оставило бы очередь QueuedInterceptor без завершения.
    }
    return _retry(err, handler, tokens.$1);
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
    final options = err.requestOptions;
    options.headers['Authorization'] = 'Bearer $accessToken';
    options.extra['_retried'] = true;
    try {
      final response = await _retryDio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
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
