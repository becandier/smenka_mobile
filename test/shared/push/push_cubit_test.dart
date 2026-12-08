import 'dart:async';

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

import '../../support/fake_web_push_platform.dart';

class _MockPushRepository extends Mock implements PushRepository {}

const _vapid = 'vapid-public-key';
final _device = PushDevice(id: 'device-1', createdAt: DateTime.utc(2026, 12));

void main() {
  late _MockPushRepository repository;
  late PushDeviceStorage storage;
  late AuthStateNotifier authNotifier;
  late FakeWebPushPlatform platform;
  late FakeForeground foreground;

  setUpAll(() => registerFallbackValue(PushDevicePlatform.web));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = PushDeviceStorage(prefs: await SharedPreferences.getInstance());
    repository = _MockPushRepository();
    authNotifier = AuthStateNotifier()
      ..setState(const AuthState.authenticated());
    platform = FakeWebPushPlatform();
    foreground = FakeForeground();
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

  PushCubit build() => PushCubit(
    repository: repository,
    storage: storage,
    authNotifier: authNotifier,
    platform: platform,
    foreground: foreground,
  );

  /// Дать отработать цепочке `_bootstrap` (несколько await подряд).
  Future<void> settle() => Future<void>.delayed(Duration.zero);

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
        await storage.setDisabledByUser(disabled: true);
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

    test('вход другим аккаунтом снова регистрирует то же устройство', () async {
      final cubit = build();
      await settle();
      authNotifier.setState(const AuthState.unauthenticated());
      await storage.clearForLogout();

      authNotifier.setState(const AuthState.authenticated());
      await settle();

      // Сервер переносит токен на новый аккаунт (upsert по токену).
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

  group('возврат во вкладку', () {
    test('разрешение выдали в настройках браузера → регистрирует', () async {
      platform.permission = WebPushPermission.denied;
      final cubit = build();
      await settle();
      expect(platform.getTokenCalls, 0);

      platform.permission = WebPushPermission.granted;
      foreground
        ..hide()
        ..show();
      await settle();

      expect(cubit.state.permission, WebPushPermission.granted);
      expect(cubit.state.isRegistered, isTrue);
      await cubit.close();
    });

    test('разрешение не менялось → повторной регистрации нет', () async {
      final cubit = build();
      await settle();

      foreground
        ..hide()
        ..show();
      await settle();

      expect(platform.getTokenCalls, 1);
      await cubit.close();
    });
  });

  test('close освобождает источник переднего плана', () async {
    final cubit = build();
    await settle();
    await cubit.close();

    expect(foreground.disposed, isTrue);
  });
}
