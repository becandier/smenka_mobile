import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';
import 'package:smenka_mobile/data/domain/auth/_auth.dart';
import 'package:smenka_mobile/data/domain/push/_push.dart';
import 'package:smenka_mobile/shared/push/_push.dart';

import '../../support/fake_app_foreground.dart';
import '../../support/fake_web_push_platform.dart';

class _MockPushRepository extends Mock implements PushRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

const _vapid = 'vapid-public-key';
const _userA = 'user-a';
const _userB = 'user-b';
final _device = PushDevice(id: 'device-1', createdAt: DateTime.utc(2026, 12));

void main() {
  late _MockPushRepository repository;
  late PushDeviceStorage storage;
  late AuthStateNotifier authNotifier;
  late FakeWebPushPlatform platform;
  late FakeAppForeground foreground;
  late _MockAuthRepository authRepository;
  late StreamController<String?> sessionEnded;
  String? userId;

  /// Пользователь сессии в общем хранилище (другие вкладки).
  String? sharedUserId;

  /// Ответы `confirmSession` по очереди; пусто — сессия жива.
  late List<bool> sessionChecks;

  setUpAll(() => registerFallbackValue(PushDevicePlatform.web));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    userId = _userA;
    storage = PushDeviceStorage(prefs: await SharedPreferences.getInstance());
    repository = _MockPushRepository();
    authNotifier = AuthStateNotifier()
      ..setState(const AuthState.authenticated());
    sessionEnded = StreamController<String?>.broadcast();
    addTearDown(sessionEnded.close);
    authRepository = _MockAuthRepository();
    when(() => authRepository.authNotifier).thenReturn(authNotifier);
    when(() => authRepository.currentUserId).thenAnswer((_) => userId);
    when(
      () => authRepository.sessionEnded,
    ).thenAnswer((_) => sessionEnded.stream);
    sharedUserId = null;
    sessionChecks = [];
    when(
      () => authRepository.sharedSessionUserId(),
    ).thenAnswer((_) async => sharedUserId);
    when(() => authRepository.confirmSession()).thenAnswer((_) async {
      if (sessionChecks.isEmpty) return true;
      final live = sessionChecks.removeAt(0);
      // Как AuthRepositoryImpl: устаревшая вкладка выходит.
      if (!live) authNotifier.setState(const AuthState.unauthenticated());
      return live;
    });
    platform = FakeWebPushPlatform();
    foreground = FakeAppForeground();
    when(() => repository.getConfig()).thenAnswer(
      (_) async =>
          const Task.success(PushConfig(enabled: true, webVapidKey: _vapid)),
    );
    when(
      () => repository.registerDevice(
        token: any(named: 'token'),
        platform: any(named: 'platform'),
        userAgent: any(named: 'userAgent'),
      ),
    ).thenAnswer((_) async => Task.success(_device));
  });

  PushCubit build({
    DateTime Function()? now,
    Duration browserTimeout = PushCubit.defaultBrowserTimeout,
    Duration tokenTimeout = PushCubit.defaultTokenTimeout,
    List<Duration> retryDelays = PushCubit.defaultRegistrationRetryDelays,
  }) => PushCubit(
    repository: repository,
    storage: storage,
    authRepository: authRepository,
    platform: platform,
    foreground: foreground,
    now: now,
    browserTimeout: browserTimeout,
    tokenTimeout: tokenTimeout,
    registrationRetryDelays: retryDelays,
  );

  /// Дать отработать цепочке `_bootstrap` (несколько await подряд).
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  /// Сессия закончилась во всём браузере (`clearTokens`, отложенная очистка
  /// мёртвой пары): событие, затем выход вкладки — как в `AuthTokenStorage`.
  void endBrowserSession([String? user = _userA]) {
    sessionEnded.add(user);
    authNotifier.setState(const AuthState.unauthenticated());
  }

  group('регистрация устройства', () {
    test(
      'разрешение уже есть → регистрирует и запоминает устройство',
      () async {
        final cubit = build();
        await settle();

        expect(cubit.state.serverEnabled, isTrue);
        expect(cubit.state.isSupported, isTrue);
        expect(cubit.state.isRegistered, isTrue);
        expect(platform.vapidKeys, [_vapid]);
        verify(
          () => repository.registerDevice(
            token: 'fcm-token-1',
            platform: PushDevicePlatform.web,
            userAgent: 'TestAgent/1.0',
          ),
        ).called(1);
        expect(storage.deviceId, 'device-1');
        expect(storage.token, 'fcm-token-1');
        expect(platform.exclusiveRuns, 1);
        await cubit.close();
      },
    );

    test('разрешения нет → не регистрирует и не спрашивает сам', () async {
      platform.permission = WebPushPermission.notDetermined;
      final cubit = build();
      await settle();

      expect(cubit.state.isRegistered, isFalse);
      expect(platform.requestPermissionCalls, 0);
      expect(platform.getTokenCalls, 0);
      await cubit.close();
    });

    test(
      'пользователь выключил push на устройстве → не регистрирует',
      () async {
        await storage.setDisabledFor(_userA, disabled: true);
        final cubit = build();
        await settle();

        expect(cubit.state.isDisabledByUser, isTrue);
        expect(platform.getTokenCalls, 0);
        await cubit.close();
      },
    );

    test('сервер выключил push → не регистрирует, enabled=false', () async {
      when(
        () => repository.getConfig(),
      ).thenAnswer((_) async => const Task.success(PushConfig(enabled: false)));
      final cubit = build();
      await settle();

      expect(cubit.state.serverEnabled, isFalse);
      expect(platform.getTokenCalls, 0);
      await cubit.close();
    });

    test(
      'конфиг не загрузился → состояние неизвестно, регистрации нет',
      () async {
        when(() => repository.getConfig()).thenAnswer(
          (_) async => const Task.failure(
            ApiException.network(message: 'offline', code: 'NETWORK_ERROR'),
          ),
        );
        final cubit = build();
        await settle();

        expect(cubit.state.serverEnabled, isNull);
        expect(platform.getTokenCalls, 0);
        await cubit.close();
      },
    );

    test('браузер не поддерживает push → не регистрирует', () async {
      platform.supported = false;
      final cubit = build();
      await settle();

      expect(cubit.state.isSupported, isFalse);
      expect(platform.getTokenCalls, 0);
      await cubit.close();
    });

    test('FCM не выдал токен → устройство не записано', () async {
      platform.tokenError = Exception('messaging/token-subscribe-failed');
      final cubit = build();
      await settle();

      expect(cubit.state.isRegistered, isFalse);
      expect(storage.deviceId, isNull);
      verifyNever(
        () => repository.registerDevice(
          token: any(named: 'token'),
          platform: any(named: 'platform'),
          userAgent: any(named: 'userAgent'),
        ),
      );
      await cubit.close();
    });

    test('не web → кубит пустой, сервер не спрашивает', () async {
      platform = FakeWebPushPlatform(isWeb: false);
      final cubit = build();
      await settle();

      expect(cubit.state, const PushState());
      verifyNever(() => repository.getConfig());
      await cubit.close();
    });
  });

  group('вход и выход', () {
    test('без входа ничего не делает, после входа регистрирует', () async {
      authNotifier.setState(const AuthState.unauthenticated());
      final cubit = build();
      await settle();
      verifyNever(() => repository.getConfig());

      authNotifier.setState(const AuthState.authenticated());
      await settle();

      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });

    test('выход сбрасывает состояние устройства', () async {
      final cubit = build();
      await settle();
      expect(cubit.state.isRegistered, isTrue);

      authNotifier.setState(const AuthState.unauthenticated());

      expect(cubit.state.isRegistered, isFalse);
      expect(cubit.state.serverEnabled, isNull);
      await cubit.close();
    });

    test('выход во время регистрации → устройство не записывается за '
        'вышедшего', () async {
      platform.tokenGate = Completer<void>();
      final cubit = build();
      await settle();

      authNotifier.setState(const AuthState.unauthenticated());
      platform.tokenGate?.complete();
      await settle();

      expect(storage.deviceId, isNull);
      expect(cubit.state.isRegistered, isFalse);
      verifyNever(
        () => repository.registerDevice(
          token: any(named: 'token'),
          platform: any(named: 'platform'),
          userAgent: any(named: 'userAgent'),
        ),
      );
      await cubit.close();
    });

    test('быстрый перевход во время регистрации прошлой сессии → новая '
        'сессия регистрируется сама', () async {
      platform.tokenGate = Completer<void>();
      final cubit = build();
      await settle();

      authNotifier
        ..setState(const AuthState.unauthenticated())
        ..setState(const AuthState.authenticated());
      await settle();
      platform.tokenGate?.complete();
      await settle();

      expect(platform.getTokenCalls, 2);
      expect(cubit.state.isRegistered, isTrue);
      expect(storage.deviceId, 'device-1');
      await cubit.close();
    });

    test('вход другим аккаунтом регистрирует устройство заново', () async {
      final cubit = build();
      await settle();
      authNotifier.setState(const AuthState.unauthenticated());
      await settle();

      userId = _userB;
      authNotifier.setState(const AuthState.authenticated());
      await settle();

      expect(storage.deviceUserId, _userB);
      // Тот же токен: сервер переносит устройство на новый аккаунт.
      verify(
        () => repository.registerDevice(
          token: 'fcm-token-1',
          platform: PushDevicePlatform.web,
          userAgent: any(named: 'userAgent'),
        ),
      ).called(2);
      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });
  });

  group('выход: отписка — по концу сессии в браузере', () {
    test('сессия в браузере закончилась (выход, сбой refresh, очистка '
        'мёртвой пары) → браузер отписан, устройство стёрто', () async {
      final cubit = build();
      await settle();
      expect(storage.deviceUserId, _userA);
      final runsBefore = platform.exclusiveRuns;

      endBrowserSession();
      await settle();

      expect(platform.deleteTokenCalls, 1);
      expect(platform.exclusiveRuns, runsBefore + 1);
      // Шторка: показанные push вышедшего закрыты.
      expect(platform.closeNotificationsCalls, 1);
      expect(storage.deviceId, isNull);
      expect(storage.token, isNull);
      expect(storage.deviceUserId, isNull);
      expect(cubit.state.isRegistered, isFalse);
      await cubit.close();
    });

    test('вкладка забыла только свою сессию (forgetSession) → подписка и '
        'устройство остаются', () async {
      final cubit = build();
      await settle();

      authNotifier.setState(const AuthState.unauthenticated());
      await settle();

      expect(platform.deleteTokenCalls, 0);
      expect(platform.closeNotificationsCalls, 0);
      expect(storage.deviceId, 'device-1');
      expect(storage.token, 'fcm-token-1');
      expect(cubit.state.isRegistered, isFalse);
      await cubit.close();
    });

    test('устройство уже записано за другим пользователем (вход в другой '
        'вкладке) → не трогаем', () async {
      final cubit = build();
      await settle();
      await storage.saveDevice(id: 'device-b', token: 'fcm-b', userId: _userB);

      endBrowserSession();
      await settle();

      expect(platform.deleteTokenCalls, 0);
      expect(storage.deviceId, 'device-b');
      await cubit.close();
    });

    test('запуск без сессии с оставшимся устройством → отписка', () async {
      await storage.saveDevice(id: 'device-1', token: 'fcm-0', userId: _userA);
      authNotifier.setState(const AuthState.unauthenticated());
      final cubit = build();
      await settle();

      expect(platform.deleteTokenCalls, 1);
      expect(storage.deviceId, isNull);
      await cubit.close();
    });

    test('выход без устройства → браузер не трогаем', () async {
      platform.permission = WebPushPermission.notDetermined;
      final cubit = build();
      await settle();

      endBrowserSession();
      await settle();

      expect(platform.deleteTokenCalls, 0);
      await cubit.close();
    });

    test('вошёл пользователь, выключивший push, а устройство — за прежним '
        '→ отписка', () async {
      await storage.saveDevice(id: 'device-1', token: 'fcm-0', userId: _userA);
      await storage.setDisabledFor(_userB, disabled: true);
      userId = _userB;
      final cubit = build();
      await settle();

      expect(platform.getTokenCalls, 0);
      expect(platform.deleteTokenCalls, 1);
      expect(storage.deviceId, isNull);
      await cubit.close();
    });

    test('вошёл другой пользователь с push → устройство переходит к нему '
        'регистрацией, без отписки', () async {
      await storage.saveDevice(id: 'device-1', token: 'fcm-0', userId: _userA);
      userId = _userB;
      final cubit = build();
      await settle();

      expect(platform.deleteTokenCalls, 0);
      expect(storage.deviceUserId, _userB);
      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });
  });

  group('повтор регистрации после временной ошибки', () {
    const delays = [
      Duration(milliseconds: 10),
      Duration(milliseconds: 20),
      Duration(milliseconds: 30),
    ];
    const offline = Task<PushDevice>.failure(
      ApiException.network(message: 'offline', code: 'NETWORK_ERROR'),
    );
    const badGateway = Task<PushDevice>.failure(
      ApiException.server(message: 'Bad Gateway', code: 'UNKNOWN_ERROR'),
    );

    var registrationCalls = 0;
    int registrations() => registrationCalls;

    void answerRegistrations(List<Task<PushDevice>> answers) {
      registrationCalls = 0;
      when(
        () => repository.registerDevice(
          token: any(named: 'token'),
          platform: any(named: 'platform'),
          userAgent: any(named: 'userAgent'),
        ),
      ).thenAnswer((_) async {
        registrationCalls++;
        return answers.isEmpty ? Task.success(_device) : answers.removeAt(0);
      });
    }

    Future<void> wait(Duration duration) =>
        Future<void>.delayed(duration + const Duration(milliseconds: 5));

    test('сеть и 5xx/502 → повтор по паузам до успеха', () async {
      answerRegistrations([offline, badGateway]);
      final cubit = build(retryDelays: delays);
      await settle();
      expect(cubit.state.isRegistered, isFalse);

      await wait(delays[0]);
      await wait(delays[1]);

      expect(registrations(), 3);
      expect(cubit.state.isRegistered, isTrue);
      expect(storage.deviceId, 'device-1');
      await cubit.close();
    });

    test('500 бэкенда (ERROR) — тоже временная', () async {
      answerRegistrations([
        const Task<PushDevice>.failure(
          ApiException.server(message: 'Внутренняя ошибка', code: 'ERROR'),
        ),
      ]);
      final cubit = build(retryDelays: delays);
      await settle();

      await wait(delays[0]);

      expect(registrations(), 2);
      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });

    test('4xx — без повтора', () async {
      answerRegistrations([
        const Task<PushDevice>.failure(
          ApiException.validation(
            message: 'bad',
            errors: {},
            code: 'VALIDATION_ERROR',
          ),
        ),
      ]);
      final cubit = build(retryDelays: delays);
      await settle();

      await wait(delays.last * 2);

      expect(registrations(), 1);
      expect(cubit.state.isRegistered, isFalse);
      await cubit.close();
    });

    test('паузы кончились → повтор при возврате во вкладку', () async {
      answerRegistrations([offline, offline, offline, offline]);
      final cubit = build(retryDelays: delays);
      await settle();
      for (final delay in delays) {
        await wait(delay);
      }
      expect(registrations(), 4);
      await wait(delays.last * 2);
      expect(registrations(), 4);

      foreground
        ..setForeground(value: false)
        ..setForeground(value: true);
      await settle();

      expect(registrations(), 5);
      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });

    test('возврат во вкладку не ждёт таймер', () async {
      answerRegistrations([offline]);
      final cubit = build(retryDelays: [const Duration(minutes: 1)]);
      await settle();

      foreground
        ..setForeground(value: false)
        ..setForeground(value: true);
      await settle();

      expect(registrations(), 2);
      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });

    test('close() отменяет таймер повтора', () {
      fakeAsync((async) {
        answerRegistrations([offline]);
        final cubit = build(retryDelays: delays);
        async.flushMicrotasks();
        expect(registrations(), 1);
        expect(async.nonPeriodicTimerCount, 1);

        unawaited(cubit.close());
        async.flushMicrotasks();

        expect(async.nonPeriodicTimerCount, 0);
      });
    });

    test('disable() отменяет таймер повтора', () {
      fakeAsync((async) {
        answerRegistrations([offline]);
        final cubit = build(retryDelays: delays);
        async.flushMicrotasks();
        expect(async.nonPeriodicTimerCount, 1);

        unawaited(cubit.disable());
        async.flushMicrotasks();

        expect(cubit.state.isDisabledByUser, isTrue);
        expect(async.nonPeriodicTimerCount, 0);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('выход отменяет повтор', () async {
      answerRegistrations([offline]);
      final cubit = build(retryDelays: delays);
      await settle();

      authNotifier.setState(const AuthState.unauthenticated());
      await wait(delays.last * 2);

      expect(registrations(), 1);
      await cubit.close();
    });
  });

  group('устаревшая вкладка не действует от имени своей сессии', () {
    test('в другой вкладке вошёл другой пользователь → регистрации нет, '
        'вкладка выходит', () async {
      sessionChecks = [false];
      final cubit = build();
      await settle();

      expect(platform.getTokenCalls, 0);
      expect(authNotifier.isAuthenticated, isFalse);
      expect(storage.hasDevice, isFalse);
      await cubit.close();
    });

    test(
      'сменился, пока шёл getToken → POST /push/devices не уходит',
      () async {
        sessionChecks = [true, false];
        final cubit = build();
        await settle();

        expect(platform.getTokenCalls, 1);
        verifyNever(
          () => repository.registerDevice(
            token: any(named: 'token'),
            platform: any(named: 'platform'),
            userAgent: any(named: 'userAgent'),
          ),
        );
        await cubit.close();
      },
    );

    test('выключение из устаревшей вкладки → чужое устройство не '
        'удаляется', () async {
      final cubit = build();
      await settle();
      await storage.saveDevice(id: 'device-b', token: 'fcm-b', userId: _userB);
      sessionChecks = [false];

      final error = await cubit.disable();

      expect(error, isNull);
      verifyNever(() => repository.deleteDevice(any()));
      expect(platform.deleteTokenCalls, 0);
      expect(storage.deviceId, 'device-b');
      expect(storage.isDisabledFor(_userA), isFalse);
      await cubit.close();
    });

    test('владелец снова в сессии браузера → отписки нет', () async {
      await storage.saveDevice(id: 'device-1', token: 'fcm-0', userId: _userA);
      sharedUserId = _userA;
      authNotifier.setState(const AuthState.unauthenticated());
      final cubit = build();
      await settle();

      expect(platform.deleteTokenCalls, 0);
      expect(storage.deviceId, 'device-1');
      await cubit.close();
    });
  });

  group('отписка без сети — запись остаётся до успешного повтора', () {
    test(
      'deleteToken упал при выходе → запись с владельцем и пометкой',
      () async {
        final cubit = build();
        await settle();
        platform.deleteTokenError = Exception('offline');

        endBrowserSession();
        await settle();

        expect(platform.deleteTokenCalls, 1);
        expect(storage.deviceId, 'device-1');
        expect(storage.deviceUserId, _userA);
        expect(storage.isRevokePending, isTrue);
        // Подписка браузера снята напрямую: доставка прекращается без сети.
        expect(platform.unsubscribePushCalls, 1);
        await cubit.close();
      },
    );

    test('deleteToken не ответил при выходе (таймаут) → пометка, подписка '
        'снята напрямую', () async {
      const timeout = Duration(milliseconds: 30);
      final cubit = build(browserTimeout: timeout);
      await settle();
      final gate = platform.deleteTokenGate = Completer<void>();
      addTearDown(gate.complete);

      endBrowserSession();
      await Future<void>.delayed(timeout * 3);

      expect(platform.deleteTokenCalls, 1);
      expect(storage.deviceId, 'device-1');
      expect(storage.deviceUserId, _userA);
      expect(storage.isRevokePending, isTrue);
      expect(platform.unsubscribePushCalls, 1);
      // Блокировка освобождена.
      expect(await platform.runExclusive(() async => 'free'), 'free');
      await cubit.close();
    });

    test('deleteToken удался → прямой отписки нет', () async {
      final cubit = build();
      await settle();

      endBrowserSession();
      await settle();

      expect(platform.deleteTokenCalls, 1);
      expect(platform.unsubscribePushCalls, 0);
      expect(storage.isRevokePending, isFalse);
      await cubit.close();
    });

    group('вкладка без входа повторяет отписку', () {
      Future<PushCubit> openSignedOutOffline() async {
        await storage.saveDevice(
          id: 'device-1',
          token: 'fcm-0',
          userId: _userA,
        );
        await storage.markRevokePending();
        platform.deleteTokenError = Exception('offline');
        authNotifier.setState(const AuthState.unauthenticated());
        final cubit = build();
        await settle();
        expect(platform.deleteTokenCalls, 1);
        expect(storage.isRevokePending, isTrue);
        platform.deleteTokenError = null;
        return cubit;
      }

      test('возврат во вкладку (iOS PWA из фона) → отписка', () async {
        final cubit = await openSignedOutOffline();

        foreground
          ..setForeground(value: false)
          ..setForeground(value: true);
        await settle();

        expect(platform.deleteTokenCalls, 2);
        expect(storage.hasDevice, isFalse);
        expect(storage.isRevokePending, isFalse);
        await cubit.close();
      });

      test('событие online → отписка', () async {
        final cubit = await openSignedOutOffline();

        platform.goOnline();
        await settle();

        expect(platform.deleteTokenCalls, 2);
        expect(storage.hasDevice, isFalse);
        expect(storage.isRevokePending, isFalse);
        await cubit.close();
      });

      test('устройство вошедшего в другой вкладке не трогается', () async {
        final cubit = await openSignedOutOffline();
        await storage.saveDevice(
          id: 'device-b',
          token: 'fcm-b',
          userId: _userB,
        );
        sharedUserId = _userB;

        platform.goOnline();
        foreground
          ..setForeground(value: false)
          ..setForeground(value: true);
        await settle();

        expect(platform.deleteTokenCalls, 1);
        expect(storage.deviceId, 'device-b');
        await cubit.close();
      });
    });

    test('запуск без сессии → повтор отписки, запись стёрта', () async {
      await storage.saveDevice(id: 'device-1', token: 'fcm-0', userId: _userA);
      await storage.markRevokePending();
      authNotifier.setState(const AuthState.unauthenticated());
      final cubit = build();
      await settle();

      expect(platform.deleteTokenCalls, 1);
      expect(storage.hasDevice, isFalse);
      expect(storage.isRevokePending, isFalse);
      await cubit.close();
    });

    test('вход другого пользователя → сначала повтор отписки, затем '
        'регистрация', () async {
      await storage.saveDevice(id: 'device-1', token: 'fcm-0', userId: _userA);
      await storage.markRevokePending();
      userId = _userB;
      final cubit = build();
      await settle();

      expect(platform.deleteTokenCalls, 1);
      expect(platform.getTokenCalls, 1);
      expect(storage.deviceUserId, _userB);
      expect(storage.isRevokePending, isFalse);
      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });

    test('повтор снова без сети → пометка остаётся', () async {
      await storage.saveDevice(id: 'device-1', token: 'fcm-0', userId: _userA);
      await storage.markRevokePending();
      platform.deleteTokenError = Exception('offline');
      authNotifier.setState(const AuthState.unauthenticated());
      final cubit = build();
      await settle();

      expect(storage.deviceId, 'device-1');
      expect(storage.isRevokePending, isTrue);
      await cubit.close();
    });
  });

  group('зависший браузер не держит блокировку и переключатель', () {
    const timeout = Duration(milliseconds: 30);

    test('getToken не ответил → PUSH_TOKEN_FAILED, блокировка '
        'освобождена', () async {
      platform
        ..permission = WebPushPermission.notDetermined
        ..tokenGate = Completer<void>();
      final cubit = build(browserTimeout: timeout, tokenTimeout: timeout);
      await settle();

      final error = await cubit.enable();

      expect(error?.code, PushCubit.tokenFailedCode);
      expect(cubit.state.isBusy, isFalse);
      // Следующее действие под блокировкой не ждёт зависший getToken.
      expect(await platform.runExclusive(() async => 'free'), 'free');
      await cubit.close();
    });

    test('первый getToken дольше таймаута браузера, но в пределах своего '
        '→ «Включить» проходит, всё это время загрузка', () async {
      final gate = Completer<void>();
      platform
        ..permission = WebPushPermission.notDetermined
        ..tokenGate = gate;
      final cubit = build(browserTimeout: timeout, tokenTimeout: timeout * 20);
      await settle();

      final enabling = cubit.enable();
      await Future<void>.delayed(timeout * 3);
      expect(cubit.state.isBusy, isTrue);
      gate.complete();
      final error = await enabling;

      expect(error, isNull);
      expect(cubit.state.isRegistered, isTrue);
      expect(cubit.state.isBusy, isFalse);
      await cubit.close();
    });

    test('выключение во время первой подписки с долгим getToken → ждёт её '
        'и выключает, а не PUSH_BUSY', () async {
      when(
        () => repository.deleteDevice(any()),
      ).thenAnswer((_) async => const Task<void>.success(null));
      final gate = platform.tokenGate = Completer<void>();
      final cubit = build(browserTimeout: timeout, tokenTimeout: timeout * 20);
      await settle();
      expect(platform.getTokenCalls, 1);

      final disabling = cubit.disable();
      await Future<void>.delayed(timeout * 3);
      expect(cubit.state.isBusy, isTrue);
      gate.complete();
      final error = await disabling;

      expect(error, isNull);
      verify(() => repository.deleteDevice('device-1')).called(1);
      expect(cubit.state.toggle, PushToggle.off);
      await cubit.close();
    });

    test('deleteToken не ответил → выключение всё равно завершается', () async {
      when(
        () => repository.deleteDevice(any()),
      ).thenAnswer((_) async => const Task<void>.success(null));
      final cubit = build(browserTimeout: timeout);
      await settle();
      platform.deleteTokenGate = Completer<void>();

      final error = await cubit.disable();

      expect(error, isNull);
      expect(cubit.state.toggle, PushToggle.off);
      expect(cubit.state.isBusy, isFalse);
      await cubit.close();
    });

    test('блокировку держит другая вкладка → PUSH_BUSY, выключение не '
        'выполнится и позже', () async {
      final cubit = build(browserTimeout: timeout);
      await settle();
      final held = Completer<void>();
      final holder = platform.runExclusive(() => held.future);

      final error = await cubit.disable();

      expect(error?.code, PushCubit.busyCode);
      expect(cubit.state.isBusy, isFalse);
      held.complete();
      await holder;
      await settle();
      verifyNever(() => repository.deleteDevice(any()));
      expect(storage.deviceId, 'device-1');
      expect(storage.isDisabledFor(_userA), isFalse);
      expect(cubit.state.isDisabledByUser, isFalse);
      await cubit.close();
    });

    test('выключение не дождалось идущей регистрации → PUSH_BUSY, '
        'переключатель свободен', () async {
      final stuck = Completer<Task<PushDevice>>();
      addTearDown(() => stuck.complete(Task.success(_device)));
      when(
        () => repository.registerDevice(
          token: any(named: 'token'),
          platform: any(named: 'platform'),
          userAgent: any(named: 'userAgent'),
        ),
      ).thenAnswer((_) => stuck.future);
      final cubit = build(browserTimeout: timeout, tokenTimeout: timeout);
      await settle();

      final error = await cubit.disable();

      expect(error?.code, PushCubit.busyCode);
      expect(cubit.state.isBusy, isFalse);
      verifyNever(() => repository.deleteDevice(any()));
      await cubit.close();
    });
  });

  group('флаг «выключено» — по пользователю', () {
    test('A выключил → B на том же устройстве получает push, A после '
        'перевхода — выключено', () async {
      when(
        () => repository.deleteDevice(any()),
      ).thenAnswer((_) async => const Task<void>.success(null));
      final cubit = build();
      await settle();
      expect(await cubit.disable(), isNull);
      final tokensBefore = platform.getTokenCalls;

      authNotifier.setState(const AuthState.unauthenticated());
      await settle();
      expect(storage.isDisabledFor(_userA), isTrue);

      userId = _userB;
      authNotifier.setState(const AuthState.authenticated());
      await settle();
      expect(cubit.state.isDisabledByUser, isFalse);
      expect(cubit.state.isRegistered, isTrue);
      expect(platform.getTokenCalls, tokensBefore + 1);

      authNotifier.setState(const AuthState.unauthenticated());
      await settle();
      userId = _userA;
      authNotifier.setState(const AuthState.authenticated());
      await settle();
      expect(cubit.state.isDisabledByUser, isTrue);
      expect(cubit.state.toggle, PushToggle.off);
      expect(platform.getTokenCalls, tokensBefore + 1);
      await cubit.close();
    });
  });

  group('гонки вкладок и сессий', () {
    test('сессия в браузере закончилась, пока шла запись устройства → '
        'браузер отписан', () async {
      when(
        () => repository.registerDevice(
          token: any(named: 'token'),
          platform: any(named: 'platform'),
          userAgent: any(named: 'userAgent'),
        ),
      ).thenAnswer((_) async {
        endBrowserSession();
        await settle();
        return Task.success(_device);
      });
      final cubit = build();
      await settle();
      await settle();

      expect(platform.deleteTokenCalls, 1);
      expect(storage.deviceId, isNull);
      expect(cubit.state.isRegistered, isFalse);
      await cubit.close();
    });

    test('вкладка вышла одна, пока шла запись устройства → устройство '
        'записано, подписка жива', () async {
      when(
        () => repository.registerDevice(
          token: any(named: 'token'),
          platform: any(named: 'platform'),
          userAgent: any(named: 'userAgent'),
        ),
      ).thenAnswer((_) async {
        authNotifier.setState(const AuthState.unauthenticated());
        return Task.success(_device);
      });
      final cubit = build();
      await settle();

      expect(platform.deleteTokenCalls, 0);
      expect(storage.deviceId, 'device-1');
      expect(storage.deviceUserId, _userA);
      expect(cubit.state.isRegistered, isFalse);
      await cubit.close();
    });

    test('push выключили в другой вкладке, пока ждали блокировку → '
        'регистрации нет', () async {
      platform.beforeExclusive = () => SharedPreferences.setMockInitialValues({
        'push_disabled_users': '{"user-a":true}',
      });
      final cubit = build();
      await settle();

      expect(platform.getTokenCalls, 0);
      expect(cubit.state.isDisabledByUser, isTrue);
      expect(cubit.state.toggle, PushToggle.off);
      await cubit.close();
    });

    test(
      'конфиг не загрузился на старте → повтор при возврате во вкладку',
      () async {
        var configCalls = 0;
        when(() => repository.getConfig()).thenAnswer((_) async {
          configCalls++;
          return configCalls == 1
              ? const Task.failure(ApiException.network(message: 'offline'))
              : const Task.success(
                  PushConfig(enabled: true, webVapidKey: _vapid),
                );
        });
        final cubit = build();
        await settle();
        expect(cubit.state.serverEnabled, isNull);
        expect(platform.getTokenCalls, 0);

        foreground
          ..setForeground(value: false)
          ..setForeground(value: true);
        await settle();

        expect(configCalls, 2);
        expect(cubit.state.serverEnabled, isTrue);
        expect(cubit.state.isRegistered, isTrue);
        await cubit.close();
      },
    );

    test('конфиг загружен → при возврате во вкладку повторно не '
        'запрашивается', () async {
      final cubit = build();
      await settle();

      foreground
        ..setForeground(value: false)
        ..setForeground(value: true);
      await settle();

      verify(() => repository.getConfig()).called(1);
      await cubit.close();
    });
  });

  group('возврат во вкладку', () {
    test('разрешение выдали в настройках браузера → регистрирует', () async {
      platform.permission = WebPushPermission.denied;
      final cubit = build();
      await settle();
      expect(platform.getTokenCalls, 0);

      platform.permission = WebPushPermission.granted;
      foreground
        ..setForeground(value: false)
        ..setForeground(value: true);
      await settle();

      expect(cubit.state.permission, WebPushPermission.granted);
      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });

    test('разрешение не менялось → повторной регистрации нет', () async {
      final cubit = build();
      await settle();

      foreground
        ..setForeground(value: false)
        ..setForeground(value: true);
      await settle();

      expect(platform.getTokenCalls, 1);
      await cubit.close();
    });
  });

  group('нажатие на push', () {
    test('холодный старт по push_notification_id → запрос открыть', () async {
      platform.launchNotificationId = 'n-1';
      final cubit = build();
      await settle();

      final request = cubit.state.pendingOpen;
      expect(request?.notificationId, 'n-1');
      // id забран: повторная сборка шелла его не откроет.
      expect(platform.launchNotificationId, isNull);
      await cubit.close();
    });

    test('сообщение SW открытому окну → запрос открыть', () async {
      final cubit = build();
      await settle();
      expect(cubit.state.pendingOpen, isNull);

      platform.emit(const WebPushOpened('n-2'));
      await settle();

      expect(cubit.state.pendingOpen?.notificationId, 'n-2');
      await cubit.close();
    });

    test('повторное нажатие на то же уведомление — новый запрос', () async {
      final cubit = build();
      await settle();

      platform.emit(const WebPushOpened('n-2'));
      await settle();
      final first = cubit.state.pendingOpen;
      expect(first, isNotNull);
      if (first == null) return;
      expect(cubit.consumePendingOpen(first), isTrue);

      platform.emit(const WebPushOpened('n-2'));
      await settle();

      expect(cubit.state.pendingOpen?.notificationId, 'n-2');
      expect(cubit.state.pendingOpen, isNot(first));
      await cubit.close();
    });

    test('запрос забирается ровно один раз', () async {
      platform.launchNotificationId = 'n-1';
      final cubit = build();
      await settle();
      final request = cubit.state.pendingOpen;
      expect(request, isNotNull);
      if (request == null) return;

      expect(cubit.consumePendingOpen(request), isTrue);
      expect(cubit.consumePendingOpen(request), isFalse);
      expect(cubit.state.pendingOpen, isNull);
      await cubit.close();
    });

    test('нажатие до входа ждёт входа и переживает его', () async {
      authNotifier.setState(const AuthState.unauthenticated());
      platform.launchNotificationId = 'n-1';
      final cubit = build();
      await settle();
      expect(cubit.state.pendingOpen?.notificationId, 'n-1');

      authNotifier.setState(const AuthState.authenticated());
      await settle();

      expect(cubit.state.pendingOpen?.notificationId, 'n-1');
      await cubit.close();
    });

    test('push при видимом окне не трогает запрос открыть', () async {
      final cubit = build();
      await settle();

      platform.emit(const WebPushReceived());
      await settle();

      expect(cubit.state.pendingOpen, isNull);
      await cubit.close();
    });
  });

  group('плашка', () {
    final now = DateTime.utc(2026, 12, 9, 12);

    PushCubit buildAt(DateTime moment) => build(now: () => moment);

    test('разрешение не запрашивалось → «Включите уведомления»', () async {
      platform.permission = WebPushPermission.notDetermined;
      final cubit = buildAt(now);
      await settle();

      expect(cubit.state.banner, PushBanner.enable);
      await cubit.close();
    });

    test('разрешение уже есть или запрещено → плашки нет', () async {
      for (final permission in [
        WebPushPermission.granted,
        WebPushPermission.denied,
      ]) {
        platform.permission = permission;
        final cubit = buildAt(now);
        await settle();

        expect(cubit.state.banner, PushBanner.none, reason: '$permission');
        await cubit.close();
      }
    });

    test('браузер не поддерживает push → плашки нет', () async {
      platform
        ..permission = WebPushPermission.notDetermined
        ..supported = false;
      final cubit = buildAt(now);
      await settle();

      expect(cubit.state.banner, PushBanner.none);
      await cubit.close();
    });

    test(
      'сервер выключил push или конфиг не загрузился → плашки нет',
      () async {
        platform.permission = WebPushPermission.notDetermined;
        for (final config in <Task<PushConfig>>[
          const Task.success(PushConfig(enabled: false)),
          const Task.failure(ApiException.network(message: 'offline')),
        ]) {
          when(() => repository.getConfig()).thenAnswer((_) async => config);
          final cubit = buildAt(now);
          await settle();

          expect(cubit.state.banner, PushBanner.none);
          await cubit.close();
        }
      },
    );

    test('без входа плашки нет', () async {
      platform.permission = WebPushPermission.notDetermined;
      authNotifier.setState(const AuthState.unauthenticated());
      final cubit = buildAt(now);
      await settle();

      expect(cubit.state.banner, PushBanner.none);
      await cubit.close();
    });

    test('«Не сейчас» скрывает на 7 дней, потом плашка возвращается', () async {
      platform.permission = WebPushPermission.notDetermined;
      final cubit = buildAt(now);
      await settle();

      await cubit.snoozeBanner();

      expect(cubit.state.banner, PushBanner.none);
      expect(storage.bannerSnoozedUntil, now.add(const Duration(days: 7)));
      await cubit.close();

      final sixDaysLater = buildAt(now.add(const Duration(days: 6)));
      await settle();
      expect(sixDaysLater.state.banner, PushBanner.none);
      await sixDaysLater.close();

      final weekLater = buildAt(now.add(const Duration(days: 7)));
      await settle();
      expect(weekLater.state.banner, PushBanner.enable);
      await weekLater.close();
    });

    test(
      'iPhone в обычной вкладке Safari → «Установите на экран „Домой“»',
      () async {
        platform
          ..isIos = true
          ..isStandalone = false
          // Safari вне установленного приложения push не поддерживает.
          ..supported = false
          ..permission = WebPushPermission.unsupported;
        final cubit = buildAt(now);
        await settle();

        expect(cubit.state.banner, PushBanner.install);
        await cubit.snoozeBanner();
        expect(cubit.state.banner, PushBanner.none);
        await cubit.close();
      },
    );

    test('iPhone, установленное приложение → обычная плашка', () async {
      platform
        ..isIos = true
        ..isStandalone = true
        ..permission = WebPushPermission.notDetermined;
      final cubit = buildAt(now);
      await settle();

      expect(cubit.state.banner, PushBanner.enable);
      await cubit.close();
    });

    test('«Включить» → системный запрос и регистрация', () async {
      platform.permission = WebPushPermission.notDetermined;
      final cubit = buildAt(now);
      await settle();

      final error = await cubit.enable();

      expect(error, isNull);
      expect(platform.requestPermissionCalls, 1);
      expect(cubit.state.permission, WebPushPermission.granted);
      expect(cubit.state.isRegistered, isTrue);
      expect(cubit.state.banner, PushBanner.none);
      expect(cubit.state.toggle, PushToggle.on);
      expect(cubit.state.isBusy, isFalse);
      await cubit.close();
    });

    test('запрос разрешения уходит синхронно, до первого await', () async {
      platform.permission = WebPushPermission.notDetermined;
      final cubit = buildAt(now);
      await settle();

      final pending = cubit.enable();
      // Ни одного шага event loop после вызова: так ведёт себя обработчик
      // нажатия, внутри которого iOS разрешает запрос.
      expect(platform.requestPermissionCalls, 1);
      await pending;
      await cubit.close();
    });

    test('отказ в системном запросе → без регистрации и без ошибки', () async {
      platform
        ..permission = WebPushPermission.notDetermined
        ..permissionAnswer = WebPushPermission.denied;
      final cubit = buildAt(now);
      await settle();

      final error = await cubit.enable();

      expect(error, isNull);
      expect(platform.getTokenCalls, 0);
      expect(cubit.state.banner, PushBanner.none);
      expect(cubit.state.toggle, PushToggle.blocked);
      await cubit.close();
    });
  });

  group('переключатель', () {
    test('состояния: включён, выключен, запрещён, скрыт', () async {
      final cubit = build();
      await settle();
      expect(cubit.state.toggle, PushToggle.on);
      await cubit.close();

      platform.permission = WebPushPermission.notDetermined;
      final notAsked = build();
      await settle();
      expect(notAsked.state.toggle, PushToggle.off);
      await notAsked.close();

      platform.permission = WebPushPermission.denied;
      final denied = build();
      await settle();
      expect(denied.state.toggle, PushToggle.blocked);
      await denied.close();

      platform
        ..permission = WebPushPermission.granted
        ..supported = false;
      final unsupported = build();
      await settle();
      expect(unsupported.state.toggle, PushToggle.hidden);
      await unsupported.close();

      platform.supported = true;
      when(
        () => repository.getConfig(),
      ).thenAnswer((_) async => const Task.success(PushConfig(enabled: false)));
      final serverOff = build();
      await settle();
      expect(serverOff.state.toggle, PushToggle.hidden);
      await serverOff.close();
    });

    test('выключение: DELETE, deleteToken, флаг — и без регистрации при '
        'следующем запуске', () async {
      when(
        () => repository.deleteDevice(any()),
      ).thenAnswer((_) async => const Task<void>.success(null));
      final cubit = build();
      await settle();

      final error = await cubit.disable();

      expect(error, isNull);
      verify(() => repository.deleteDevice('device-1')).called(1);
      expect(platform.deleteTokenCalls, 1);
      expect(storage.deviceId, isNull);
      expect(storage.token, isNull);
      expect(storage.isDisabledFor(_userA), isTrue);
      expect(cubit.state.toggle, PushToggle.off);
      await cubit.close();

      final restarted = build();
      await settle();
      expect(platform.getTokenCalls, 1);
      expect(restarted.state.toggle, PushToggle.off);
      await restarted.close();
    });

    test(
      'устройство уже удалено на сервере (404) → выключение успешно',
      () async {
        when(() => repository.deleteDevice(any())).thenAnswer(
          (_) async => const Task<void>.failure(
            ApiException.server(
              message: 'Not found',
              code: PushCubit.deviceNotFoundCode,
            ),
          ),
        );
        final cubit = build();
        await settle();

        expect(await cubit.disable(), isNull);
        expect(storage.isDisabledFor(_userA), isTrue);
        expect(cubit.state.toggle, PushToggle.off);
        await cubit.close();
      },
    );

    test(
      'ошибка сети при выключении → остаётся включённым, ошибка с кодом',
      () async {
        when(() => repository.deleteDevice(any())).thenAnswer(
          (_) async => const Task<void>.failure(
            ApiException.network(message: 'offline', code: 'NETWORK_ERROR'),
          ),
        );
        final cubit = build();
        await settle();

        final error = await cubit.disable();

        expect(error?.code, 'NETWORK_ERROR');
        expect(platform.deleteTokenCalls, 0);
        expect(storage.deviceId, 'device-1');
        expect(storage.isDisabledFor(_userA), isFalse);
        expect(cubit.state.toggle, PushToggle.on);
        expect(cubit.state.isBusy, isFalse);
        await cubit.close();
      },
    );

    test('включение после выключения снимает флаг и регистрирует', () async {
      await storage.setDisabledFor(_userA, disabled: true);
      final cubit = build();
      await settle();
      expect(cubit.state.toggle, PushToggle.off);

      final error = await cubit.enable();

      expect(error, isNull);
      // Разрешение уже есть — системный запрос не нужен.
      expect(platform.requestPermissionCalls, 0);
      expect(storage.isDisabledFor(_userA), isFalse);
      expect(cubit.state.toggle, PushToggle.on);
      await cubit.close();
    });

    test(
      'ошибка регистрации при включении → выключен, ошибка с кодом',
      () async {
        await storage.setDisabledFor(_userA, disabled: true);
        when(
          () => repository.registerDevice(
            token: any(named: 'token'),
            platform: any(named: 'platform'),
            userAgent: any(named: 'userAgent'),
          ),
        ).thenAnswer(
          (_) async => const Task.failure(
            ApiException.server(message: 'Bad Gateway', code: 'INTERNAL_ERROR'),
          ),
        );
        final cubit = build();
        await settle();

        final error = await cubit.enable();

        expect(error?.code, 'INTERNAL_ERROR');
        expect(cubit.state.toggle, PushToggle.off);
        await cubit.close();
      },
    );

    test('FCM не выдал токен → PUSH_TOKEN_FAILED', () async {
      platform
        ..permission = WebPushPermission.notDetermined
        ..tokenError = Exception('messaging/failed-service-worker');
      final cubit = build();
      await settle();

      final error = await cubit.enable();

      expect(error?.code, PushCubit.tokenFailedCode);
      expect(cubit.state.toggle, PushToggle.off);
      await cubit.close();
    });

    test(
      'выключение ждёт идущую регистрацию и удаляет её устройство',
      () async {
        when(
          () => repository.deleteDevice(any()),
        ).thenAnswer((_) async => const Task<void>.success(null));
        platform.tokenGate = Completer<void>();
        // Устройство сохранено прошлым запуском, регистрация обновляет его.
        await storage.saveDevice(
          id: 'device-1',
          token: 'fcm-token-0',
          userId: _userA,
        );
        final cubit = build();
        await settle();
        expect(cubit.state.toggle, PushToggle.on);

        final disabling = cubit.disable();
        platform.tokenGate?.complete();
        await disabling;

        expect(storage.deviceId, isNull);
        expect(storage.isDisabledFor(_userA), isTrue);
        expect(cubit.state.toggle, PushToggle.off);
        await cubit.close();
      },
    );
  });

  test('close освобождает источник переднего плана', () async {
    final cubit = build();
    await settle();
    await cubit.close();

    expect(foreground.disposed, isTrue);
  });
}
