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
import 'package:smenka_mobile/core/network/dio_headers_intercaption.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/data/api/local/auth_token_storage.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/auth/models/_models.dart';
import 'package:smenka_mobile/data/domain/push/_push.dart';
import 'package:smenka_mobile/data/infrastructure/auth/datasource/auth_datasource.dart';
import 'package:smenka_mobile/data/infrastructure/auth/repositories/auth_repository_impl.dart';
import 'package:smenka_mobile/shared/push/_push.dart';

import '../../support/fake_app_foreground.dart';
import '../../support/fake_web_push_platform.dart';
import '../../support/test_jwt.dart';

/// Регрессия по ревью авторизации (checklist_notifications): сценарии
/// S1–S5 ревьюера и смежные, на НАСТОЯЩЕМ `Dio` с подменённым транспортом и
/// настоящим [AuthTokenStorage] поверх общего `localStorage` вкладок.
/// Каждый запрос ограничен таймаут-гардом: зависание = провал теста.

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockAuthDataSource extends Mock implements AuthDataSource {}

class _MockPushRepository extends Mock implements PushRepository {}

const _accessKey = 'auth_access_token';
const _refreshKey = 'auth_refresh_token';
const _guard = Duration(seconds: 3);

/// Транспорт по сценарию. Читает тело запроса, как настоящий: так видно, что
/// повтор multipart отправил файл, а не упал на finalized `FormData`.
class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this.route);

  final FutureOr<(int, Object?)> Function(RequestOptions options) route;
  final List<RequestOptions> requests = [];
  final List<String> bodies = [];

  /// Bearer каждого запроса на момент отправки: повтор меняет заголовки
  /// того же [RequestOptions], поэтому из [requests] его не восстановить.
  final List<String?> bearers = [];

  /// Bearer запросов к [path] в порядке отправки.
  List<String?> bearersFor(String path) => [
    for (var i = 0; i < requests.length; i++)
      if (requests[i].path == path) bearers[i],
  ];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    bearers.add(_bearer(options));
    final bytes = <int>[];
    if (requestStream != null) await requestStream.forEach(bytes.addAll);
    bodies.add(utf8.decode(bytes, allowMalformed: true));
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

  /// `refresh_token` из тел запросов к [path] — `/auth/refresh` или
  /// `/auth/logout`.
  List<String?> refreshTokensSentTo(String path) => [
    for (final request in requests)
      if (request.path == path)
        switch (request.data) {
          {'refresh_token': final String token} => token,
          _ => null,
        },
  ];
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final x1 = testJwt('user-x', '1');
  final x2 = testJwt('user-x', '2');
  final x3 = testJwt('user-x', '3');
  final y1 = testJwt('user-y', '1');
  final r1 = testJwt('user-x', 'r1');
  final r2 = testJwt('user-x', 'r2');
  final r3 = testJwt('user-x', 'r3');
  final ry = testJwt('user-y', 'r1');

  late Map<String, String> localStorage;
  late _MockSecureStorage secure;
  late AuthTokenStorage tokens;
  late AuthStateNotifier authNotifier;

  setUpAll(() => registerFallbackValue(PushDevicePlatform.web));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    localStorage = {_accessKey: x1, _refreshKey: r1};
    secure = _MockSecureStorage();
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

  /// Цепочка как в проде (`lib/app/main_app/locator/services/dio.dart`).
  Dio buildDio(
    _ScriptedAdapter adapter, {
    AuthTokenStorage? tabTokens,
    AuthStateNotifier? tabAuth,
    Duration stalePairGrace = Duration.zero,
  }) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;
    dio.interceptors.addAll([
      AuthInterceptor(
        tokenStorage: tabTokens ?? tokens,
        authNotifier: tabAuth ?? authNotifier,
        dio: dio,
        stalePairGrace: stalePairGrace,
      ),
      DioHeadersIntercaption(),
      ApiResponseInterceptor(),
      ApiErrorInterceptor(),
    ]);
    return dio;
  }

  Future<Object?> send(Future<Response<dynamic>> request) async {
    try {
      return (await request.timeout(_guard)).data;
    } on DioException catch (e) {
      return e;
    }
  }

  /// web push вкладки (`web_push`): `PushCubit` поверх настоящего
  /// [AuthRepositoryImpl] и общего `localStorage`. По умолчанию устройство
  /// `device-1` записано за `user-x`, а сервер push выключил — регистраций
  /// нет, тест видит только отписку. [pushEnabled] — сервер push включил,
  /// `POST /push/devices` отвечает `device-x`.
  Future<
    ({
      AuthRepositoryImpl auth,
      _MockAuthDataSource dataSource,
      FakeWebPushPlatform platform,
      PushDeviceStorage devices,
      _MockPushRepository pushRepository,
      PushCubit cubit,
      FakeAppForeground foreground,
    })
  >
  openPush({
    AuthTokenStorage? tabTokens,
    AuthStateNotifier? tabAuth,
    bool withDevice = true,
    bool pushEnabled = false,
    WebPushPermission permission = WebPushPermission.granted,
  }) async {
    final devices = PushDeviceStorage(
      prefs: await SharedPreferences.getInstance(),
    );
    if (withDevice) {
      await devices.saveDevice(
        id: 'device-1',
        token: 'fcm-1',
        userId: 'user-x',
      );
    }
    final platform = FakeWebPushPlatform(permission: permission);
    final dataSource = _MockAuthDataSource();
    final auth = AuthRepositoryImpl(
      dataSource: dataSource,
      tokenStorage: tabTokens ?? tokens,
      authNotifier: tabAuth ?? authNotifier,
      pushDeviceStorage: devices,
      pushPlatform: platform,
    );
    final pushRepository = _MockPushRepository();
    when(pushRepository.getConfig).thenAnswer(
      (_) async => Task.success(
        PushConfig(enabled: pushEnabled, webVapidKey: pushEnabled ? 'k' : null),
      ),
    );
    when(
      () => pushRepository.registerDevice(
        token: any(named: 'token'),
        platform: any(named: 'platform'),
        userAgent: any(named: 'userAgent'),
      ),
    ).thenAnswer(
      (_) async => Task.success(
        PushDevice(id: 'device-x', createdAt: DateTime.utc(2026, 12)),
      ),
    );
    when(
      () => pushRepository.deleteDevice(any()),
    ).thenAnswer((_) async => const Task<void>.success(null));
    final foreground = FakeAppForeground();
    final cubit = PushCubit(
      repository: pushRepository,
      storage: devices,
      authRepository: auth,
      platform: platform,
      foreground: foreground,
    );
    addTearDown(cubit.close);
    await pumpEventQueue();
    return (
      auth: auth,
      dataSource: dataSource,
      platform: platform,
      devices: devices,
      pushRepository: pushRepository,
      cubit: cubit,
      foreground: foreground,
    );
  }

  ApiException? apiError(Object? result) => switch (result) {
    DioException(error: final ApiException error) => error,
    _ => null,
  };

  FormData photoForm() => FormData.fromMap({
    'file': MultipartFile.fromBytes([1, 2, 3], filename: 'p.jpg'),
    'category': 'checklist_photo',
  });

  group('S1: пара из хранилища', () {
    test('access из хранилища уже истёк → один refresh её refresh-токеном и '
        'повтор', () async {
      // Другая вкладка давно ротировала R1→R2, X2 уже истёк; в кэше X1.
      localStorage
        ..[_accessKey] = x2
        ..[_refreshKey] = r2;
      final adapter = _ScriptedAdapter((options) {
        if (options.path == '/auth/refresh') {
          return switch (options.data) {
            {'refresh_token': final String token} when token == r2 => _ok({
              'access_token': x3,
              'refresh_token': r3,
            }),
            _ => _error(401, 'INVALID_TOKEN'),
          };
        }
        return _bearer(options) == x3
            ? _ok({'id': 1})
            : _error(401, 'INVALID_TOKEN');
      });

      final result = await send(buildDio(adapter).get<dynamic>('/shifts'));

      expect(result, {'id': 1});
      expect(adapter.refreshTokensSentTo('/auth/refresh'), [r2]);
      expect(adapter.bearersFor('/shifts'), [x1, x2, x3]);
      expect(localStorage, {_accessKey: x3, _refreshKey: r3});
      expect(authNotifier.isAuthenticated, isTrue);
    });

    test('и её refresh отозван → выход, refresh не больше одного', () async {
      localStorage
        ..[_accessKey] = x2
        ..[_refreshKey] = r2;
      final adapter = _ScriptedAdapter(
        (options) => _error(401, 'INVALID_TOKEN'),
      );

      final result = await send(buildDio(adapter).get<dynamic>('/shifts'));

      expect(apiError(result), isA<UnauthorizedException>());
      expect(adapter.count('/auth/refresh'), 1);
      expect(authNotifier.isAuthenticated, isFalse);
      await pumpEventQueue();
      expect(localStorage, isEmpty);
    });
  });

  group('S2: повтор multipart', () {
    test('после refresh FormData отправляется заново', () async {
      final adapter = _ScriptedAdapter((options) {
        if (options.path == '/auth/refresh') {
          return _ok({'access_token': x2, 'refresh_token': r2});
        }
        return _bearer(options) == x2
            ? _ok({'id': 'f1'})
            : _error(401, 'INVALID_TOKEN');
      });

      final result = await send(
        buildDio(adapter).post<dynamic>('/files', data: photoForm()),
      );

      expect(result, {'id': 'f1'});
      expect(adapter.requests.map((r) => r.path), [
        '/files',
        '/auth/refresh',
        '/files',
      ]);
      final retryBody = adapter.bodies.last;
      expect(retryBody, contains('filename="p.jpg"'));
      expect(retryBody, contains('checklist_photo'));
    });

    test('повтор с парой из хранилища, затем после refresh — оба раза с '
        'телом', () async {
      localStorage
        ..[_accessKey] = x2
        ..[_refreshKey] = r2;
      final adapter = _ScriptedAdapter((options) {
        if (options.path == '/auth/refresh') {
          return _ok({'access_token': x3, 'refresh_token': r3});
        }
        return _bearer(options) == x3
            ? _ok({'id': 'f1'})
            : _error(401, 'INVALID_TOKEN');
      });

      final result = await send(
        buildDio(adapter).post<dynamic>('/files', data: photoForm()),
      );

      expect(result, {'id': 'f1'});
      final fileBodies = [
        for (var i = 0; i < adapter.requests.length; i++)
          if (adapter.requests[i].path == '/files') adapter.bodies[i],
      ];
      expect(fileBodies, hasLength(3));
      expect(fileBodies, everyElement(contains('filename="p.jpg"')));
    });
  });

  group('S3: сессия закончилась, пока шёл refresh', () {
    /// Refresh ждёт [gate]; [refreshStarted] — запрос refresh дошёл до
    /// сервера. Отзыв пары (`/auth/logout`) сервер принимает.
    _ScriptedAdapter gatedRefresh(
      Completer<void> refreshStarted,
      Completer<void> gate,
    ) => _ScriptedAdapter((options) async {
      if (options.path == '/auth/refresh') {
        refreshStarted.complete();
        await gate.future;
        return _ok({'access_token': x2, 'refresh_token': r2});
      }
      if (options.path == '/auth/logout') return _ok({'message': 'ok'});
      return _bearer(options) == x2
          ? _ok({'id': 1})
          : _error(401, 'INVALID_TOKEN');
    });

    test('выход в этой вкладке → пара не воскресает, её refresh '
        'отозван', () async {
      final refreshStarted = Completer<void>();
      final gate = Completer<void>();
      final adapter = gatedRefresh(refreshStarted, gate);

      final pending = send(buildDio(adapter).get<dynamic>('/shifts'));
      await refreshStarted.future;
      // AuthRepositoryImpl.logout: очистка и unauthenticated.
      await tokens.clearTokens();
      authNotifier.setState(const AuthState.unauthenticated());
      gate.complete();
      final result = await pending;

      expect(apiError(result), isA<UnauthorizedException>());
      expect(localStorage, isEmpty);
      expect(tokens.hasTokens, isFalse);
      expect(authNotifier.isAuthenticated, isFalse);
      expect(adapter.refreshTokensSentTo('/auth/logout'), [r2]);
      expect(adapter.bearersFor('/shifts'), [x1]);
    });

    test('вход под другим пользователем в этой вкладке → пара Y не '
        'перезаписана', () async {
      final refreshStarted = Completer<void>();
      final gate = Completer<void>();
      final adapter = gatedRefresh(refreshStarted, gate);

      final pending = send(buildDio(adapter).get<dynamic>('/shifts'));
      await refreshStarted.future;
      await tokens.clearTokens();
      await tokens.beginSession(accessToken: y1, refreshToken: ry);
      gate.complete();
      final result = await pending;

      expect(apiError(result), isA<UnauthorizedException>());
      expect(localStorage, {_accessKey: y1, _refreshKey: ry});
      expect(tokens.accessToken, y1);
      expect(authNotifier.isAuthenticated, isTrue);
      expect(adapter.refreshTokensSentTo('/auth/logout'), [r2]);
      // Запрос сессии X не повторён ни с её новой парой, ни от имени Y.
      expect(adapter.bearersFor('/shifts'), [x1]);
    });

    test(
      'другая вкладка вышла → пара не воскресает, вкладка выходит',
      () async {
        final refreshStarted = Completer<void>();
        final gate = Completer<void>();
        final adapter = gatedRefresh(refreshStarted, gate);

        final pending = send(buildDio(adapter).get<dynamic>('/shifts'));
        await refreshStarted.future;
        localStorage.clear();
        gate.complete();
        final result = await pending;

        expect(apiError(result), isA<UnauthorizedException>());
        expect(localStorage, isEmpty);
        expect(authNotifier.isAuthenticated, isFalse);
        expect(adapter.refreshTokensSentTo('/auth/logout'), [r2]);
      },
    );

    test('другая вкладка вошла под другим пользователем → её пара цела, '
        'вкладка выходит без очистки хранилища', () async {
      final refreshStarted = Completer<void>();
      final gate = Completer<void>();
      final adapter = gatedRefresh(refreshStarted, gate);

      final pending = send(buildDio(adapter).get<dynamic>('/shifts'));
      await refreshStarted.future;
      localStorage
        ..[_accessKey] = y1
        ..[_refreshKey] = ry;
      gate.complete();
      final result = await pending;

      expect(apiError(result), isA<UnauthorizedException>());
      expect(localStorage, {_accessKey: y1, _refreshKey: ry});
      expect(tokens.hasTokens, isFalse);
      expect(authNotifier.isAuthenticated, isFalse);
      expect(adapter.refreshTokensSentTo('/auth/logout'), [r2]);
    });
  });

  test('S4: другая вкладка вошла под другим пользователем → запрос X не '
      'повторяется от имени Y', () async {
    final adapter = _ScriptedAdapter((options) {
      if (options.path == '/auth/refresh') return _error(401, 'INVALID_TOKEN');
      return _bearer(options) == x1
          ? _error(401, 'INVALID_TOKEN')
          : _ok({'as': _bearer(options)});
    });
    // Вкладка B: выход X и вход Y — в общем хранилище пара Y.
    localStorage
      ..[_accessKey] = y1
      ..[_refreshKey] = ry;

    final result = await send(
      buildDio(adapter).post<dynamic>('/shifts/start', data: {'x': 1}),
    );

    expect(apiError(result), isA<UnauthorizedException>());
    expect(adapter.bearers, [x1]);
    expect(adapter.count('/auth/refresh'), 0);
    expect(localStorage, {_accessKey: y1, _refreshKey: ry});
    expect(tokens.hasTokens, isFalse);
    expect(authNotifier.isAuthenticated, isFalse);
  });

  test('S5: пара не записалась, второй 401 из той же пачки → без отката '
      'кэша и без выхода', () async {
    when(
      () => secure.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenThrow(Exception('QuotaExceededError'));
    final live = <String>{r1};
    var issued = 2;
    final adapter = _ScriptedAdapter((options) {
      if (options.path == '/auth/refresh') {
        final token = switch (options.data) {
          {'refresh_token': final String token} => token,
          _ => '',
        };
        // Refresh одноразовый: повтор со старым — отказ, как на сервере.
        if (!live.remove(token)) return _error(401, 'INVALID_TOKEN');
        issued++;
        live.add('R$issued');
        return _ok({
          'access_token': testJwt('user-x', '$issued'),
          'refresh_token': testJwt('user-x', 'r$issued'),
        });
      }
      final bearer = _bearer(options);
      return bearer == x1 ? _error(401, 'INVALID_TOKEN') : _ok({'ok': bearer});
    });
    final dio = buildDio(adapter);

    final results = await Future.wait([
      send(dio.get<dynamic>('/a')),
      send(dio.get<dynamic>('/b')),
    ]);

    expect(results, [
      {'ok': x3},
      {'ok': x3},
    ]);
    expect(adapter.count('/auth/refresh'), 1);
    expect(authNotifier.isAuthenticated, isTrue);
    expect(tokens.accessToken, x3);
    expect(tokens.refreshToken, r3);
  });

  // Повторное ревью авторизации, п.1 (проба P1): на web запись в
  // `localStorage` асинхронная (ключ и шифрование), удаление синхронное.
  test('P1: выход во время записи обновлённой пары → пара не остаётся в '
      'хранилище, перезагрузка страницы не «входит»', () async {
    final writeStarted = Completer<void>();
    final gate = Completer<void>();
    when(
      () => secure.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((inv) async {
      if (!writeStarted.isCompleted) writeStarted.complete();
      await gate.future;
      await Future<void>.delayed(Duration.zero);
      localStorage[inv.namedArguments[#key] as String] =
          inv.namedArguments[#value] as String;
    });
    final dataSource = _MockAuthDataSource();
    when(
      () => dataSource.logout(refreshToken: any(named: 'refreshToken')),
    ).thenAnswer((_) async {});
    final repository = AuthRepositoryImpl(
      dataSource: dataSource,
      tokenStorage: tokens,
      authNotifier: authNotifier,
      pushDeviceStorage: PushDeviceStorage(
        prefs: await SharedPreferences.getInstance(),
      ),
      pushPlatform: FakeWebPushPlatform(),
    );
    final adapter = _ScriptedAdapter((options) {
      if (options.path == '/auth/refresh') {
        return _ok({'access_token': x2, 'refresh_token': r2});
      }
      if (options.path == '/auth/logout') return _ok({'message': 'ok'});
      return _bearer(options) == x2
          ? _ok({'id': 1})
          : _error(401, 'INVALID_TOKEN');
    });

    final pending = send(buildDio(adapter).get<dynamic>('/shifts'));
    // Интерсептор пишет ротированную пару (x2, r2) — пользователь жмёт
    // «Выйти».
    await writeStarted.future;
    final logout = repository.logout();
    await pumpEventQueue();
    // Выход не ждёт записи.
    expect(authNotifier.isAuthenticated, isFalse);
    expect(tokens.hasTokens, isFalse);
    gate.complete();
    await logout;
    final result = await pending;

    expect(apiError(result), isA<UnauthorizedException>());
    expect(adapter.bearersFor('/shifts'), [x1]);
    expect(localStorage, isEmpty);
    verify(() => dataSource.logout(refreshToken: r2)).called(1);
    final reloadedTab = AuthTokenStorage(
      prefs: await SharedPreferences.getInstance(),
      secureStorage: secure,
    );
    await reloadedTab.init();
    expect(reloadedTab.hasTokens, isFalse);
  });

  // Повторное ревью авторизации, п.2 (проба P2).
  test('P2: две вкладки рефрешат одним refresh, отказ второй пришёл раньше '
      'записи первой → выходит только вторая, пару первой не стирает ни она, '
      'ни отложенная проверка', () async {
    final tabB = AuthTokenStorage(
      prefs: await SharedPreferences.getInstance(),
      secureStorage: secure,
    );
    await tabB.init();
    final authB = AuthStateNotifier()
      ..setState(const AuthState.authenticated());
    final pushB = await openPush(tabTokens: tabB, tabAuth: authB);
    final aRefreshArrived = Completer<void>();
    final releaseA = Completer<void>();
    var r1Used = false;
    Future<(int, Object?)> server(RequestOptions options) async {
      if (options.path == '/auth/refresh') {
        final token = switch (options.data) {
          {'refresh_token': final String token} => token,
          _ => null,
        };
        if (token == r1 && !r1Used) {
          // Сервер принял refresh вкладки A, ответ задерживается.
          r1Used = true;
          aRefreshArrived.complete();
          await releaseA.future;
          return _ok({'access_token': x2, 'refresh_token': r2});
        }
        return _error(401, 'INVALID_TOKEN');
      }
      if (options.path == '/auth/logout') return _ok({'message': 'ok'});
      return _bearer(options) == x2
          ? _ok({'id': 1})
          : _error(401, 'INVALID_TOKEN');
    }

    const grace = Duration(milliseconds: 100);
    final adapterA = _ScriptedAdapter(server);
    final adapterB = _ScriptedAdapter(server);
    final pendingA = send(
      buildDio(adapterA, stalePairGrace: grace).get<dynamic>('/a'),
    );
    await aRefreshArrived.future;
    final resultB = await send(
      buildDio(
        adapterB,
        tabTokens: tabB,
        tabAuth: authB,
        stalePairGrace: grace,
      ).get<dynamic>('/b'),
    );
    releaseA.complete();
    final resultA = await pendingA;

    expect(resultA, {'id': 1});
    expect(authNotifier.isAuthenticated, isTrue);
    expect(apiError(resultB), isA<UnauthorizedException>());
    expect(authB.isAuthenticated, isFalse);
    expect(tabB.hasTokens, isFalse);
    expect(localStorage, {_accessKey: x2, _refreshKey: r2});
    expect(adapterA.count('/auth/logout') + adapterB.count('/auth/logout'), 0);

    await Future<void>.delayed(grace * 3);
    expect(localStorage, {_accessKey: x2, _refreshKey: r2});
    // web_push: сессия в браузере жива (её ведёт A) — проигравшая вкладка
    // подписку и устройство не трогает.
    expect(pushB.platform.deleteTokenCalls, 0);
    expect(pushB.platform.closeNotificationsCalls, 0);
    expect(pushB.devices.deviceId, 'device-1');
    expect(pushB.devices.token, 'fcm-1');
  });

  group('web push: отписка — по концу сессии в браузере', () {
    test('refresh отозван, пара в хранилище мёртвая → вкладка выходит сразу, '
        'отписка — при отложенной очистке пары', () async {
      final push = await openPush();
      const grace = Duration(milliseconds: 100);
      final adapter = _ScriptedAdapter(
        (options) => _error(401, 'INVALID_TOKEN'),
      );

      final result = await send(
        buildDio(adapter, stalePairGrace: grace).get<dynamic>('/shifts'),
      );
      await pumpEventQueue();

      expect(apiError(result), isA<UnauthorizedException>());
      expect(authNotifier.isAuthenticated, isFalse);
      // Пара ещё в хранилище: её могла ротировать другая вкладка.
      expect(localStorage, {_accessKey: x1, _refreshKey: r1});
      expect(push.platform.deleteTokenCalls, 0);
      expect(push.devices.deviceId, 'device-1');

      await Future<void>.delayed(grace * 3);

      expect(localStorage, isEmpty);
      expect(push.platform.deleteTokenCalls, 1);
      expect(push.devices.deviceId, isNull);
      expect(push.devices.token, isNull);
    });

    test('ревью: вкладка 1 (X) вернулась на передний план, когда во '
        'вкладке 2 вошёл Y и включил push → регистрации нет, вкладка '
        'выходит', () async {
      final tab1 = await openPush(
        withDevice: false,
        pushEnabled: true,
        permission: WebPushPermission.notDetermined,
      );
      // Вкладка 2: вошёл Y, разрешил уведомления (разрешение общее для
      // браузера) и зарегистрировал устройство.
      localStorage
        ..[_accessKey] = y1
        ..[_refreshKey] = ry;
      await tab1.devices.saveDevice(
        id: 'device-y',
        token: 'fcm-y',
        userId: 'user-y',
      );
      tab1.platform.permission = WebPushPermission.granted;

      tab1.foreground
        ..setForeground(value: false)
        ..setForeground(value: true);
      await pumpEventQueue();

      expect(tab1.platform.getTokenCalls, 0);
      verifyNever(
        () => tab1.pushRepository.registerDevice(
          token: any(named: 'token'),
          platform: any(named: 'platform'),
          userAgent: any(named: 'userAgent'),
        ),
      );
      expect(tab1.devices.deviceId, 'device-y');
      expect(tab1.devices.deviceUserId, 'user-y');
      expect(authNotifier.isAuthenticated, isFalse);
      // Пара Y цела: вкладка забыла только свою сессию.
      expect(localStorage, {_accessKey: y1, _refreshKey: ry});
    });

    test('выключение из устаревшей вкладки 1 (X) после входа Y во вкладке '
        '2 → устройство Y не удаляется', () async {
      final tab1 = await openPush(withDevice: false, pushEnabled: true);
      expect(tab1.devices.deviceUserId, 'user-x');
      localStorage
        ..[_accessKey] = y1
        ..[_refreshKey] = ry;
      await tab1.devices.saveDevice(
        id: 'device-y',
        token: 'fcm-y',
        userId: 'user-y',
      );

      final error = await tab1.cubit.disable();

      expect(error, isNull);
      verifyNever(() => tab1.pushRepository.deleteDevice(any()));
      expect(tab1.platform.deleteTokenCalls, 0);
      expect(tab1.devices.deviceId, 'device-y');
      expect(tab1.devices.isDisabledFor('user-x'), isFalse);
      expect(authNotifier.isAuthenticated, isFalse);
    });

    test('явный выход → push_token серверу, отписка и очистка '
        'устройства', () async {
      final push = await openPush();
      when(
        () => push.dataSource.logout(
          refreshToken: any(named: 'refreshToken'),
          pushToken: any(named: 'pushToken'),
        ),
      ).thenAnswer((_) async {});

      await push.auth.logout();
      await pumpEventQueue();

      verify(
        () => push.dataSource.logout(refreshToken: r1, pushToken: 'fcm-1'),
      ).called(1);
      expect(push.platform.deleteTokenCalls, 1);
      expect(push.platform.closeNotificationsCalls, 1);
      expect(push.devices.deviceId, isNull);
    });
  });
}
