import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required AuthTokenStorage tokenStorage,
    required AuthStateNotifier authNotifier,
    required Dio dio,
    @visibleForTesting Dio? refreshDio,
  }) : _tokenStorage = tokenStorage,
       _authNotifier = authNotifier,
       _dio = dio,
       _refreshDioOverride = refreshDio;

  final AuthTokenStorage _tokenStorage;
  final AuthStateNotifier _authNotifier;
  final Dio _dio;

  /// Тестовый сим: подменяет Dio для запроса `/auth/refresh`. В проде `null` —
  /// используется отдельный «чистый» Dio без интерцепторов
  /// (см. [_refreshTokens]).
  final Dio? _refreshDioOverride;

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

    final String newAccessToken;
    try {
      final tokens = await _refreshTokens(refreshToken);
      await _tokenStorage.saveTokens(
        accessToken: tokens.$1,
        refreshToken: tokens.$2,
      );
      newAccessToken = tokens.$1;
    } catch (_) {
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
    }

    return _retry(err, handler, newAccessToken);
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
      final response = await _dio.fetch<dynamic>(options);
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
    final refreshDio =
        _refreshDioOverride ??
        Dio(
          BaseOptions(
            baseUrl: _dio.options.baseUrl,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        );

    final response = await refreshDio.post<Map<String, dynamic>>(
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
    await _tokenStorage.clearTokens();
    _authNotifier.setState(const AuthState.unauthenticated());
  }
}
