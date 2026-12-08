import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/core/network/auth_interceptor.dart';
import 'package:smenka_mobile/data/api/local/auth_token_storage.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/auth/models/_models.dart';

import '../../support/test_jwt.dart';

class _MockTokenStorage extends Mock implements AuthTokenStorage {}

class _MockAuthNotifier extends Mock implements AuthStateNotifier {}

class _MockDio extends Mock implements Dio {}

class _MockRequestHandler extends Mock implements RequestInterceptorHandler {}

class _MockErrorHandler extends Mock implements ErrorInterceptorHandler {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

const _accessKey = 'auth_access_token';
const _refreshKey = 'auth_refresh_token';

/// Secure storage поверх общего [store] — так на web выглядит `localStorage`,
/// который делят все вкладки.
FlutterSecureStorage _sharedSecureStorage(Map<String, String> store) {
  final secure = _MockSecureStorage();
  when(
    () => secure.read(key: any(named: 'key')),
  ).thenAnswer((inv) async => store[inv.namedArguments[#key] as String]);
  when(
    () => secure.write(
      key: any(named: 'key'),
      value: any(named: 'value'),
    ),
  ).thenAnswer((inv) async {
    final key = inv.namedArguments[#key] as String;
    final value = inv.namedArguments[#value] as String?;
    if (value == null) {
      store.remove(key);
    } else {
      store[key] = value;
    }
  });
  when(
    () => secure.delete(key: any(named: 'key')),
  ).thenAnswer((inv) async => store.remove(inv.namedArguments[#key] as String));
  return secure;
}

Response<Map<String, dynamic>> _refreshResponse(
  String access,
  String refresh,
) => Response<Map<String, dynamic>>(
  requestOptions: RequestOptions(path: '/auth/refresh'),
  statusCode: 200,
  data: {
    'data': {'access_token': access, 'refresh_token': refresh},
  },
);

DioException _refreshRejected() {
  final options = RequestOptions(path: '/auth/refresh');
  return DioException(
    requestOptions: options,
    response: Response<dynamic>(requestOptions: options, statusCode: 401),
  );
}

DioException _dioError(
  String path, {
  int? statusCode,
  Map<String, dynamic>? extra,
  String? accessToken,
}) {
  final options = RequestOptions(path: path);
  if (extra != null) options.extra.addAll(extra);
  if (accessToken != null) {
    options.headers['Authorization'] = 'Bearer $accessToken';
  }
  return DioException(
    requestOptions: options,
    response: statusCode == null
        ? null
        : Response<dynamic>(requestOptions: options, statusCode: statusCode),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockTokenStorage storage;
  late _MockAuthNotifier notifier;
  late _MockDio dio;
  // Повтор идёт через отдельный Dio без AuthInterceptor (дедлок
  // QueuedInterceptor, см. auth_interceptor_real_dio_test.dart).
  late _MockDio retryDio;
  late AuthInterceptor interceptor;

  setUpAll(() {
    registerFallbackValue(RequestOptions(path: '/'));
    registerFallbackValue(_dioError('/'));
    registerFallbackValue(const AuthState.unknown());
    registerFallbackValue(
      Response<dynamic>(requestOptions: RequestOptions(path: '/')),
    );
  });

  setUp(() {
    storage = _MockTokenStorage();
    when(
      () => storage.reload(),
    ).thenAnswer((_) async => TokenReloadResult.synced);
    when(() => storage.sessionGeneration).thenReturn(0);
    notifier = _MockAuthNotifier();
    dio = _MockDio();
    retryDio = _MockDio();
    when(
      () => dio.options,
    ).thenReturn(BaseOptions(baseUrl: 'https://x/api/v1'));
    interceptor = AuthInterceptor(
      tokenStorage: storage,
      authNotifier: notifier,
      dio: dio,
      retryDio: retryDio,
    );
  });

  group('onRequest', () {
    test('добавляет Bearer-заголовок при наличии access-токена', () {
      when(() => storage.accessToken).thenReturn('TOK');
      final options = RequestOptions(path: '/shifts');
      final handler = _MockRequestHandler();

      interceptor.onRequest(options, handler);

      expect(options.headers['Authorization'], 'Bearer TOK');
      // Сессия вкладки на момент отправки — см. «запрос ушёл до выхода».
      expect(options.extra['_authSession'], 0);
      verify(() => handler.next(options)).called(1);
    });

    test('не добавляет заголовок, когда токена нет', () {
      when(() => storage.accessToken).thenReturn(null);
      final options = RequestOptions(path: '/shifts');
      final handler = _MockRequestHandler();

      interceptor.onRequest(options, handler);

      expect(options.headers.containsKey('Authorization'), isFalse);
      verify(() => handler.next(options)).called(1);
    });
  });

  group('onError', () {
    test('не-401 ошибки пропускаются без попытки рефреша', () async {
      final err = _dioError('/shifts', statusCode: 500);
      final handler = _MockErrorHandler();

      await interceptor.onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => storage.refreshToken);
    });

    test(
      'на auth-эндпоинтах рефреш не запускается (нет зацикливания)',
      () async {
        final err = _dioError('/auth/login', statusCode: 401);
        final handler = _MockErrorHandler();

        await interceptor.onError(err, handler);

        verify(() => handler.next(err)).called(1);
        verifyNever(() => storage.refreshToken);
      },
    );

    test('повторно отмеченный запрос не рефрешится (нет цикла)', () async {
      final err = _dioError(
        '/shifts',
        statusCode: 401,
        extra: {'_retried': true},
      );
      final handler = _MockErrorHandler();

      await interceptor.onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => storage.refreshToken);
    });

    test('401 без refresh → очистка токенов + unauthenticated', () async {
      when(() => storage.refreshToken).thenReturn(null);
      when(() => storage.clearTokens()).thenAnswer((_) async {});
      final err = _dioError('/shifts', statusCode: 401, accessToken: 'A1');
      final handler = _MockErrorHandler();

      await interceptor.onError(err, handler);

      verify(() => storage.clearTokens()).called(1);
      verify(
        () => notifier.setState(const AuthState.unauthenticated()),
      ).called(1);
      verify(() => handler.next(err)).called(1);
    });

    test('401 → успешный refresh → запрос повторён с новым токеном', () async {
      final refreshDio = _MockDio();
      final refreshInterceptor = AuthInterceptor(
        tokenStorage: storage,
        authNotifier: notifier,
        dio: dio,
        retryDio: retryDio,
        refreshDio: refreshDio,
      );

      when(() => storage.accessToken).thenReturn('oldA');
      when(() => storage.refreshToken).thenReturn('oldRefresh');
      when(
        () => storage.saveTokens(
          accessToken: any(named: 'accessToken'),
          refreshToken: any(named: 'refreshToken'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: '/auth/refresh'),
          data: const {
            'data': {'access_token': 'newA', 'refresh_token': 'newR'},
          },
        ),
      );
      when(() => retryDio.fetch<dynamic>(any())).thenAnswer(
        (inv) async => Response<dynamic>(
          requestOptions: inv.positionalArguments.first as RequestOptions,
          statusCode: 200,
        ),
      );

      final err = _dioError('/shifts', statusCode: 401, accessToken: 'oldA');
      final handler = _MockErrorHandler();

      await refreshInterceptor.onError(err, handler);

      // Новые токены сохранены.
      verify(
        () => storage.saveTokens(accessToken: 'newA', refreshToken: 'newR'),
      ).called(1);
      // Оригинальный запрос повторён с новым Bearer и флагом _retried.
      final retried =
          verify(() => retryDio.fetch<dynamic>(captureAny())).captured.single
              as RequestOptions;
      expect(retried.headers['Authorization'], 'Bearer newA');
      expect(retried.extra['_retried'], isTrue);
      // Ответ разрешён, дальнейшая ошибка не пробрасывается.
      verify(() => handler.resolve(any())).called(1);
      verifyNever(() => handler.next(any()));
    });
  });

  // Ревью №2: web, несколько вкладок делят токены в localStorage, кэш у
  // каждой вкладки свой. Вкладки — настоящие AuthTokenStorage поверх общего
  // хранилища.
  group('несколько вкладок web', () {
    // Access-токены — JWT: пару другой вкладки интерсептор берёт, только
    // если `sub` совпадает.
    final a1 = testJwt('user-x', '1');
    final a2 = testJwt('user-x', '2');
    // Refresh-токены — тоже JWT с `sub` (smenka_back, core/security.py).
    final r1 = testJwt('user-x', 'r1');
    final r2 = testJwt('user-x', 'r2');
    final ry = testJwt('user-y', 'r1');
    late Map<String, String> localStorage;
    late _MockDio refreshDio;

    Future<AuthTokenStorage> openTab() async {
      final prefs = await SharedPreferences.getInstance();
      final tab = AuthTokenStorage(
        prefs: prefs,
        secureStorage: _sharedSecureStorage(localStorage),
      );
      await tab.init();
      return tab;
    }

    AuthInterceptor interceptorFor(AuthTokenStorage tab) => AuthInterceptor(
      tokenStorage: tab,
      authNotifier: notifier,
      dio: dio,
      retryDio: retryDio,
      refreshDio: refreshDio,
      stalePairGrace: Duration.zero,
    );

    void stubRetrySucceeds() {
      when(() => retryDio.fetch<dynamic>(any())).thenAnswer(
        (inv) async => Response<dynamic>(
          requestOptions: inv.positionalArguments.first as RequestOptions,
          statusCode: 200,
        ),
      );
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      localStorage = {_accessKey: a1, _refreshKey: r1};
      refreshDio = _MockDio();
      stubRetrySucceeds();
    });

    test('другая вкладка уже обновила токены → повтор без refresh и без '
        'выхода', () async {
      final tabA = await openTab();
      final tabB = await openTab();
      // Вкладка A ротировала пару, сервер отозвал R1; у B в памяти A1/R1.
      await tabA.saveTokens(accessToken: a2, refreshToken: r2);

      final handler = _MockErrorHandler();
      await interceptorFor(tabB).onError(
        _dioError(
          '/notifications/unread-count',
          statusCode: 401,
          accessToken: a1,
        ),
        handler,
      );

      verifyNever(
        () => refreshDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
        ),
      );
      final retried =
          verify(() => retryDio.fetch<dynamic>(captureAny())).captured.single
              as RequestOptions;
      expect(retried.headers['Authorization'], 'Bearer $a2');
      verify(() => handler.resolve(any())).called(1);
      verifyNever(() => notifier.setState(any()));
      expect(localStorage, {_accessKey: a2, _refreshKey: r2});
      expect(tabB.refreshToken, r2);
    });

    test('refresh действительно отозван → выход, как раньше', () async {
      final tabB = await openTab();
      when(
        () => refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: any(named: 'data'),
        ),
      ).thenThrow(_refreshRejected());

      final err = _dioError('/shifts', statusCode: 401, accessToken: a1);
      final handler = _MockErrorHandler();
      await interceptorFor(tabB).onError(err, handler);

      verify(
        () => refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: {'refresh_token': r1},
        ),
      ).called(1);
      verify(
        () => notifier.setState(const AuthState.unauthenticated()),
      ).called(1);
      verify(() => handler.next(err)).called(1);
      verifyNever(() => retryDio.fetch<dynamic>(any()));
      // В хранилище тот же отклонённый refresh: вкладка выходит сразу, а
      // пару, которую никто не сменил, стирает отложенная проверка.
      expect(tabB.hasTokens, isFalse);
      await pumpEventQueue();
      expect(localStorage, isEmpty);
    });

    test('другая вкладка ротировала пару, пока шёл наш refresh → повтор с её '
        'токеном, без выхода', () async {
      final tabA = await openTab();
      final tabB = await openTab();
      when(
        () => refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async {
        // Вкладка A успела первой: R1 отозван, наш refresh получает 401.
        await tabA.saveTokens(accessToken: a2, refreshToken: r2);
        throw _refreshRejected();
      });

      final handler = _MockErrorHandler();
      await interceptorFor(tabB).onError(
        _dioError('/shifts', statusCode: 401, accessToken: a1),
        handler,
      );

      final retried =
          verify(() => retryDio.fetch<dynamic>(captureAny())).captured.single
              as RequestOptions;
      expect(retried.headers['Authorization'], 'Bearer $a2');
      verify(() => handler.resolve(any())).called(1);
      verifyNever(() => notifier.setState(any()));
      expect(localStorage, {_accessKey: a2, _refreshKey: r2});
    });

    test('очередь 401 в одной вкладке → одна ротация, остальные повторяются '
        'с новой парой', () async {
      final tab = await openTab();
      when(
        () => refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => _refreshResponse(a2, r2));
      final interceptor = interceptorFor(tab);

      // QueuedInterceptor отдаёт ошибки по одной — как здесь.
      for (final path in ['/shifts', '/notifications/unread-count']) {
        await interceptor.onError(
          _dioError(path, statusCode: 401, accessToken: a1),
          _MockErrorHandler(),
        );
      }

      // Ровно одна ротация за всю очередь: второй 401 не трогает refresh.
      verify(
        () => refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: any(named: 'data'),
        ),
      ).called(1);
      final retried = verify(
        () => retryDio.fetch<dynamic>(captureAny()),
      ).captured.cast<RequestOptions>();
      expect(retried.map((o) => o.headers['Authorization']), [
        'Bearer $a2',
        'Bearer $a2',
      ]);
      verifyNever(() => notifier.setState(any()));
    });

    test(
      'сбой повтора — ошибка запроса, а не авторизации: без выхода',
      () async {
        final tabA = await openTab();
        final tabB = await openTab();
        await tabA.saveTokens(accessToken: a2, refreshToken: r2);
        final retryError = _dioError('/shifts', statusCode: 500);
        when(() => retryDio.fetch<dynamic>(any())).thenThrow(retryError);

        final handler = _MockErrorHandler();
        await interceptorFor(tabB).onError(
          _dioError('/shifts', statusCode: 401, accessToken: a1),
          handler,
        );

        verify(() => handler.next(retryError)).called(1);
        verifyNever(() => notifier.setState(any()));
        expect(localStorage, {_accessKey: a2, _refreshKey: r2});
      },
    );

    // Ревью авторизации, п.1 (S4): вкладка B вышла и вошла под Y — в общем
    // хранилище пара Y. Повтор запроса X с токеном Y выполнил бы действие X
    // от имени Y.
    test('другая вкладка вошла под другим пользователем → без повтора и '
        'refresh, вкладка выходит, хранилище не тронуто', () async {
      final tabA = await openTab();
      final y1 = testJwt('user-y', '1');
      localStorage
        ..[_accessKey] = y1
        ..[_refreshKey] = ry;

      final err = _dioError('/shifts/start', statusCode: 401, accessToken: a1);
      final handler = _MockErrorHandler();
      await interceptorFor(tabA).onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => retryDio.fetch<dynamic>(any()));
      verifyNever(
        () => refreshDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
        ),
      );
      verify(
        () => notifier.setState(const AuthState.unauthenticated()),
      ).called(1);
      // Сессия Y другой вкладки цела, вкладка A свою забыла.
      expect(localStorage, {_accessKey: y1, _refreshKey: ry});
      expect(tabA.hasTokens, isFalse);
    });

    test('нечитаемый токен в хранилище считается чужим', () async {
      final tabA = await openTab();
      localStorage[_accessKey] = 'opaque';

      final err = _dioError('/shifts', statusCode: 401, accessToken: a1);
      final handler = _MockErrorHandler();
      await interceptorFor(tabA).onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => retryDio.fetch<dynamic>(any()));
      verify(
        () => notifier.setState(const AuthState.unauthenticated()),
      ).called(1);
    });

    test('запрос ушёл до выхода и входа в этой вкладке → ни повтора, ни '
        'выхода', () async {
      final tab = await openTab();
      final sentInSession = tab.sessionGeneration;
      await tab.clearTokens();
      await tab.beginSession(accessToken: a2, refreshToken: r2);

      final err = _dioError(
        '/shifts',
        statusCode: 401,
        accessToken: a1,
        extra: {'_authSession': sentInSession},
      );
      final handler = _MockErrorHandler();
      await interceptorFor(tab).onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => retryDio.fetch<dynamic>(any()));
      verifyNever(() => notifier.setState(any()));
      expect(tab.accessToken, a2);
    });

    test('запрос без токена → без повтора и без смены состояния', () async {
      final tab = await openTab();

      final err = _dioError('/shifts', statusCode: 401);
      final handler = _MockErrorHandler();
      await interceptorFor(tab).onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(() => retryDio.fetch<dynamic>(any()));
      verifyNever(() => notifier.setState(any()));
    });

    test('тело-поток не повторяется: исходная ошибка, без refresh', () async {
      final tab = await openTab();
      final err = _dioError('/files', statusCode: 401, accessToken: a1);
      err.requestOptions.data = Stream<List<int>>.value([1, 2, 3]);

      final handler = _MockErrorHandler();
      await interceptorFor(tab).onError(err, handler);

      verify(() => handler.next(err)).called(1);
      verifyNever(
        () => refreshDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
        ),
      );
      verifyNever(() => retryDio.fetch<dynamic>(any()));
    });
  });
}
