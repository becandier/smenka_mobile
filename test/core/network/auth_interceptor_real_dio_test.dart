import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/api_response_interceptor.dart';
import 'package:smenka_mobile/core/network/auth_interceptor.dart';
import 'package:smenka_mobile/core/network/dio_errors_interception.dart';
import 'package:smenka_mobile/data/api/local/auth_token_storage.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/auth/models/_models.dart';

/// `AuthInterceptor` на НАСТОЯЩЕМ `Dio` с подменённым транспортом
/// ([HttpClientAdapter]) и той же цепочкой интерсепторов, что в проде
/// (`lib/app/main_app/locator/services/dio.dart`).
///
/// `QueuedInterceptor` обрабатывает ошибки строго по одной: следующая ждёт,
/// пока текущий `onError` вызовет `next`/`resolve`/`reject`. Повтор запроса
/// через тот же `Dio` проходит через ту же очередь — если повтор падает,
/// его ошибка встаёт за текущей, а текущая ждёт повтор. Каждый запрос здесь
/// ограничен таймаут-гардом: зависание = провал теста, а не вечный прогон.

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

const _accessKey = 'auth_access_token';
const _refreshKey = 'auth_refresh_token';
const _guard = Duration(seconds: 3);

/// Транспорт по сценарию: [route] получает запрос и отвечает статусом и
/// телом или бросает (сетевой сбой). Запоминает все запросы.
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this.route);

  final FutureOr<(int, Object?)> Function(RequestOptions options) route;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = await route(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}

  int count(String path) => requests.where((r) => r.path == path).length;
}

String? _bearer(RequestOptions options) =>
    (options.headers['Authorization'] as String?)?.replaceFirst('Bearer ', '');

(int, Object?) _ok(Object? data) => (200, {'data': data, 'error': null});

(int, Object?) _error(int status, String code) => (
  status,
  {
    'data': null,
    'error': {'code': code, 'message': code},
  },
);

Never _offline(RequestOptions options) => throw DioException.connectionError(
  requestOptions: options,
  reason: 'offline',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, String> localStorage;
  late AuthTokenStorage tokens;
  late AuthStateNotifier authNotifier;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    localStorage = {_accessKey: 'A1', _refreshKey: 'R1'};
    final secure = _MockSecureStorage();
    when(() => secure.read(key: any(named: 'key'))).thenAnswer(
      (inv) async => localStorage[inv.namedArguments[#key] as String],
    );
    when(
      () => secure.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((inv) async {
      localStorage[inv.namedArguments[#key] as String] =
          inv.namedArguments[#value] as String;
    });
    when(() => secure.delete(key: any(named: 'key'))).thenAnswer(
      (inv) async => localStorage.remove(inv.namedArguments[#key] as String),
    );
    tokens = AuthTokenStorage(
      prefs: await SharedPreferences.getInstance(),
      secureStorage: secure,
    );
    await tokens.init();
    authNotifier = AuthStateNotifier()
      ..setState(const AuthState.authenticated());
  });

  /// Цепочка как в проде: auth → разворачивание `{data}` → ошибки API.
  Dio buildDio(_ScriptedAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    dio.interceptors.addAll([
      // Без подмен: refresh и повтор — продовые экземпляры по умолчанию,
      // с транспортом основного Dio.
      AuthInterceptor(
        tokenStorage: tokens,
        authNotifier: authNotifier,
        dio: dio,
        stalePairGrace: Duration.zero,
      ),
      ApiResponseInterceptor(),
      ApiErrorInterceptor(),
    ]);
    return dio;
  }

  /// `/shifts` с A1 — 401, refresh — новая пара, `/shifts` с A2 — [retry].
  _ScriptedAdapter adapterWithRetry(
    FutureOr<(int, Object?)> Function(RequestOptions options) retry,
  ) => _ScriptedAdapter((options) {
    if (options.path == '/auth/refresh') {
      return _ok({'access_token': 'A2', 'refresh_token': 'R2'});
    }
    if (_bearer(options) == 'A1') return _error(401, 'UNAUTHORIZED');
    return retry(options);
  });

  Future<Object?> request(Dio dio, String path) async {
    try {
      final response = await dio.get<dynamic>(path).timeout(_guard);
      return response.data;
    } on DioException catch (e) {
      return e;
    }
  }

  ApiException? apiError(Object? result) => switch (result) {
    DioException(error: final ApiException error) => error,
    _ => null,
  };

  group('повтор после refresh', () {
    test('повтор успешен → ответ развёрнут из конверта', () async {
      final adapter = adapterWithRetry((_) => _ok({'id': 'shift-1'}));

      final result = await request(buildDio(adapter), '/shifts');

      expect(result, {'id': 'shift-1'});
      expect(adapter.count('/auth/refresh'), 1);
      expect(localStorage, {_accessKey: 'A2', _refreshKey: 'R2'});
    });

    test(
      'повтор снова падает 401 → ошибка, без зависания и без выхода',
      () async {
        final adapter = adapterWithRetry((_) => _error(401, 'UNAUTHORIZED'));

        final result = await request(buildDio(adapter), '/shifts');

        expect(apiError(result), isA<UnauthorizedException>());
        expect(adapter.count('/auth/refresh'), 1);
        expect(authNotifier.isAuthenticated, isTrue);
      },
    );

    test('повтор падает 500 → серверная ошибка, без зависания', () async {
      final adapter = adapterWithRetry((_) => _error(500, 'INTERNAL_ERROR'));

      final result = await request(buildDio(adapter), '/shifts');

      expect(apiError(result), isA<ServerException>());
      expect(apiError(result)?.code, 'INTERNAL_ERROR');
      expect(authNotifier.isAuthenticated, isTrue);
    });

    test('повтор падает сетью → сетевая ошибка, без зависания', () async {
      final adapter = adapterWithRetry(_offline);

      final result = await request(buildDio(adapter), '/shifts');

      expect(apiError(result), isA<NetworkException>());
      expect(authNotifier.isAuthenticated, isTrue);
      expect(localStorage, {_accessKey: 'A2', _refreshKey: 'R2'});
    });

    test(
      'два параллельных запроса с 401 → одна ротация, оба успешны',
      () async {
        final adapter = adapterWithRetry(
          (options) => _ok({'path': options.path}),
        );
        final dio = buildDio(adapter);

        final results = await Future.wait([
          request(dio, '/shifts'),
          request(dio, '/notifications/unread-count'),
        ]);

        expect(results, [
          {'path': '/shifts'},
          {'path': '/notifications/unread-count'},
        ]);
        expect(adapter.count('/auth/refresh'), 1);
      },
    );

    test('два параллельных запроса, повтор первого падает 500 → оба '
        'завершаются', () async {
      final adapter = adapterWithRetry(
        (options) => options.path == '/shifts'
            ? _error(500, 'INTERNAL_ERROR')
            : _ok({'path': options.path}),
      );
      final dio = buildDio(adapter);

      final results = await Future.wait([
        request(dio, '/shifts'),
        request(dio, '/notifications/unread-count'),
      ]);

      expect(apiError(results.first), isA<ServerException>());
      expect(results.last, {'path': '/notifications/unread-count'});
    });
  });

  // Сбой refresh: выход только при окончательном отказе сервера.
  group('сбой refresh', () {
    _ScriptedAdapter adapterWithRefresh(
      FutureOr<(int, Object?)> Function(RequestOptions options) refresh,
    ) => _ScriptedAdapter((options) {
      if (options.path == '/auth/refresh') return refresh(options);
      if (_bearer(options) == 'A1') return _error(401, 'UNAUTHORIZED');
      return _ok({'id': 'shift-1'});
    });

    test('сеть → без выхода, токены на месте, запрос завершается сетевой '
        'ошибкой', () async {
      var online = false;
      final adapter = adapterWithRefresh(
        (options) => online
            ? _ok({'access_token': 'A2', 'refresh_token': 'R2'})
            : _offline(options),
      );
      final dio = buildDio(adapter);

      final result = await request(dio, '/shifts');

      expect(apiError(result), isA<NetworkException>());
      expect(authNotifier.isAuthenticated, isTrue);
      expect(localStorage, {_accessKey: 'A1', _refreshKey: 'R1'});
      expect(tokens.refreshToken, 'R1');

      // Сеть вернулась — следующий запрос обновляет пару и проходит.
      online = true;
      expect(await request(dio, '/shifts'), {'id': 'shift-1'});
      expect(localStorage, {_accessKey: 'A2', _refreshKey: 'R2'});
    });

    test('503 (Caddy на автодеплое) → без выхода, серверная ошибка', () async {
      final adapter = adapterWithRefresh((_) => (503, 'Service Unavailable'));

      final result = await request(buildDio(adapter), '/shifts');

      expect(apiError(result), isA<ServerException>());
      expect(authNotifier.isAuthenticated, isTrue);
      expect(localStorage, {_accessKey: 'A1', _refreshKey: 'R1'});
    });

    test('таймаут → без выхода', () async {
      final adapter = adapterWithRefresh(
        (options) => throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 30),
          requestOptions: options,
        ),
      );

      final result = await request(buildDio(adapter), '/shifts');

      expect(apiError(result), isA<NetworkException>());
      expect(authNotifier.isAuthenticated, isTrue);
      expect(localStorage, {_accessKey: 'A1', _refreshKey: 'R1'});
    });

    test('401 INVALID_TOKEN → выход', () async {
      final adapter = adapterWithRefresh((_) => _error(401, 'INVALID_TOKEN'));

      final result = await request(buildDio(adapter), '/shifts');

      expect(apiError(result), isA<UnauthorizedException>());
      expect(authNotifier.isAuthenticated, isFalse);
      // Пару с отклонённым refresh стирает отложенная проверка.
      await pumpEventQueue();
      expect(localStorage, isEmpty);
    });
  });
}
