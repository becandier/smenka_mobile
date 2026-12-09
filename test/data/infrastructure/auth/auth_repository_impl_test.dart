import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/api/local/auth_token_storage.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';
import 'package:smenka_mobile/data/domain/auth/_auth.dart';
import 'package:smenka_mobile/data/infrastructure/auth/datasource/auth_datasource.dart';
import 'package:smenka_mobile/data/infrastructure/auth/datasource/dto/_dto.dart';
import 'package:smenka_mobile/data/infrastructure/auth/repositories/auth_repository_impl.dart';

import '../../../support/fake_web_push_platform.dart';
import '../../../support/test_jwt.dart';

class _MockAuthDataSource extends Mock implements AuthDataSource {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

const _accessKey = 'auth_access_token';
const _refreshKey = 'auth_refresh_token';

/// Выход и вход в `AuthRepositoryImpl` на web: общий для вкладок
/// `localStorage` и свой кэш у вкладки (ревью авторизации, п.4 и п.6).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final x1 = testJwt('user-x', '1');
  final x2 = testJwt('user-x', '2');
  final y1 = testJwt('user-y', '1');
  final r1 = testJwt('user-x', 'r1');
  final r2 = testJwt('user-x', 'r2');
  final ry = testJwt('user-y', 'r1');

  late Map<String, String> localStorage;
  late _MockSecureStorage secure;
  late _MockAuthDataSource dataSource;
  late AuthTokenStorage tokens;
  late AuthStateNotifier authNotifier;
  late PushDeviceStorage push;
  late FakeWebPushPlatform pushPlatform;
  late AuthRepositoryImpl repository;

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
    dataSource = _MockAuthDataSource();
    when(
      () => dataSource.logout(refreshToken: any(named: 'refreshToken')),
    ).thenAnswer((_) async {});
    push = PushDeviceStorage(prefs: await SharedPreferences.getInstance());
    pushPlatform = FakeWebPushPlatform();
    repository = AuthRepositoryImpl(
      dataSource: dataSource,
      tokenStorage: tokens,
      authNotifier: authNotifier,
      pushDeviceStorage: push,
      pushPlatform: pushPlatform,
    );
  });

  group('logout', () {
    test('отзывает refresh, чистит хранилище, выходит', () async {
      final result = await repository.logout();

      expect(result, isA<TaskSuccess<void>>());
      verify(() => dataSource.logout(refreshToken: r1)).called(1);
      expect(localStorage, isEmpty);
      expect(tokens.hasTokens, isFalse);
      expect(authNotifier.isAuthenticated, isFalse);
    });

    test('другая вкладка ротировала пару → отзывается её refresh, а не '
        'устаревший из кэша', () async {
      localStorage
        ..[_accessKey] = x2
        ..[_refreshKey] = r2;

      await repository.logout();

      verify(() => dataSource.logout(refreshToken: r2)).called(1);
      verifyNever(() => dataSource.logout(refreshToken: r1));
      expect(localStorage, isEmpty);
      expect(authNotifier.isAuthenticated, isFalse);
    });

    test('другая вкладка вошла под другим пользователем → её сессия цела, '
        'вкладка забывает свою', () async {
      localStorage
        ..[_accessKey] = y1
        ..[_refreshKey] = ry;

      await repository.logout();

      // Отзывается сессия X этой вкладки, пара Y не тронута.
      verify(() => dataSource.logout(refreshToken: r1)).called(1);
      verifyNever(() => dataSource.logout(refreshToken: ry));
      expect(localStorage, {_accessKey: y1, _refreshKey: ry});
      expect(tokens.hasTokens, isFalse);
      expect(authNotifier.isAuthenticated, isFalse);
    });

    test('сессия закрыта локально до сетевого отзыва', () async {
      int? generationDuringRevoke;
      bool? authenticatedDuringRevoke;
      when(
        () => dataSource.logout(refreshToken: any(named: 'refreshToken')),
      ).thenAnswer((_) async {
        generationDuringRevoke = tokens.sessionGeneration;
        authenticatedDuringRevoke = authNotifier.isAuthenticated;
      });
      final generationBefore = tokens.sessionGeneration;

      await repository.logout();

      // Refresh, который сейчас ведёт AuthInterceptor, уже видит новую
      // сессию и не сохранит свою пару.
      expect(generationDuringRevoke, generationBefore + 1);
      expect(authenticatedDuringRevoke, isFalse);
    });

    test('сбой сервера при отзыве → всё равно выход', () async {
      when(
        () => dataSource.logout(refreshToken: any(named: 'refreshToken')),
      ).thenThrow(Exception('offline'));

      final result = await repository.logout();

      expect(result, isA<TaskSuccess<void>>());
      expect(localStorage, isEmpty);
      expect(authNotifier.isAuthenticated, isFalse);
    });
  });

  group('confirmSession (web_push: устаревшая вкладка)', () {
    test('в хранилище та же сессия → true, вкладка остаётся', () async {
      expect(await repository.confirmSession(), isTrue);
      expect(authNotifier.isAuthenticated, isTrue);
    });

    test('другая вкладка ротировала пару того же пользователя → true, '
        'пара подхвачена', () async {
      localStorage
        ..[_accessKey] = x2
        ..[_refreshKey] = r2;

      expect(await repository.confirmSession(), isTrue);
      expect(tokens.accessToken, x2);
    });

    test('в другой вкладке вошёл другой пользователь → false, вкладка '
        'выходит, его пара цела', () async {
      localStorage
        ..[_accessKey] = y1
        ..[_refreshKey] = ry;

      expect(await repository.confirmSession(), isFalse);
      expect(authNotifier.isAuthenticated, isFalse);
      expect(tokens.hasTokens, isFalse);
      expect(localStorage, {_accessKey: y1, _refreshKey: ry});
      expect(await repository.sharedSessionUserId(), 'user-y');
    });

    test('в другой вкладке другой пользователь дописывает пару (access '
        'записан, refresh ещё нет) → false, вкладка выходит', () async {
      localStorage
        ..[_accessKey] = y1
        ..remove(_refreshKey);

      expect(await repository.confirmSession(), isFalse);
      expect(authNotifier.isAuthenticated, isFalse);
      expect(localStorage, {_accessKey: y1});
    });

    test('та же сессия дописывает ротацию (access записан, refresh ещё '
        'нет) → true', () async {
      localStorage
        ..[_accessKey] = x2
        ..remove(_refreshKey);

      expect(await repository.confirmSession(), isTrue);
      expect(authNotifier.isAuthenticated, isTrue);
    });

    test('хранилище не прочиталось → false без выхода', () async {
      when(
        () => secure.read(key: any(named: 'key')),
      ).thenThrow(Exception('storage'));

      expect(await repository.confirmSession(), isFalse);
      expect(authNotifier.isAuthenticated, isTrue);
      expect(tokens.hasTokens, isTrue);
    });

    test('в другой вкладке вышли → false, вкладка выходит', () async {
      localStorage.clear();

      expect(await repository.confirmSession(), isFalse);
      expect(authNotifier.isAuthenticated, isFalse);
      expect(await repository.sharedSessionUserId(), isNull);
    });
  });

  group('logout и web push', () {
    setUp(() {
      when(
        () => dataSource.logout(
          refreshToken: any(named: 'refreshToken'),
          pushToken: any(named: 'pushToken'),
        ),
      ).thenAnswer((_) async {});
    });

    test('передаёт push_token своего устройства; флаг «выключено» и '
        '«Не сейчас» не трогает', () async {
      await push.saveDevice(
        id: 'device-1',
        token: 'fcm-token',
        userId: 'user-x',
      );
      await push.setDisabledFor('user-x', disabled: true);
      final snoozed = DateTime.utc(2026, 12, 15);
      await push.snoozeBanner(snoozed);

      await repository.logout();

      verify(
        () => dataSource.logout(refreshToken: r1, pushToken: 'fcm-token'),
      ).called(1);
      expect(pushPlatform.exclusiveRuns, 1);
      // Отписку и очистку устройства делает PushCubit на любой выход.
      expect(pushPlatform.deleteTokenCalls, 0);
      expect(push.isDisabledFor('user-x'), isTrue);
      expect(push.bannerSnoozedUntil, snoozed);
    });

    test('push включили в другой вкладке → токен перечитывается из '
        'localStorage', () async {
      // Эта вкладка закэшировала prefs без устройства; другая записала его.
      SharedPreferences.setMockInitialValues({
        'push_device_id': 'device-2',
        'push_device_token': 'fcm-token-2',
        'push_device_user_id': 'user-x',
      });

      await repository.logout();

      verify(
        () => dataSource.logout(refreshToken: r1, pushToken: 'fcm-token-2'),
      ).called(1);
    });

    test('устройства нет → push_token не отправляется', () async {
      await repository.logout();

      verify(() => dataSource.logout(refreshToken: r1)).called(1);
    });

    test('устройство записано за другим пользователем → его токен не '
        'передаём', () async {
      await push.saveDevice(id: 'device-y', token: 'fcm-y', userId: 'user-y');

      await repository.logout();

      verify(() => dataSource.logout(refreshToken: r1)).called(1);
    });

    test('другая вкладка вошла другим аккаунтом → без push_token', () async {
      localStorage
        ..[_accessKey] = y1
        ..[_refreshKey] = ry;
      await push.saveDevice(id: 'device-x', token: 'fcm-x', userId: 'user-x');

      await repository.logout();

      verify(() => dataSource.logout(refreshToken: r1)).called(1);
    });

    test('выход во время первой регистрации ждёт её и передаёт её '
        'токен', () async {
      final registered = Completer<void>();
      final registration = pushPlatform.runExclusive(() async {
        await registered.future;
        await push.saveDevice(
          id: 'device-1',
          token: 'fcm-new',
          userId: 'user-x',
        );
      });

      final logout = repository.logout();
      await Future<void>.delayed(Duration.zero);
      expect(authNotifier.isAuthenticated, isTrue);

      registered.complete();
      await registration;
      await logout;

      expect(authNotifier.isAuthenticated, isFalse);
      verify(
        () => dataSource.logout(refreshToken: r1, pushToken: 'fcm-new'),
      ).called(1);
    });

    test('регистрация зависла → выход не ждёт дольше таймаута', () async {
      repository = AuthRepositoryImpl(
        dataSource: dataSource,
        tokenStorage: tokens,
        authNotifier: authNotifier,
        pushDeviceStorage: push,
        pushPlatform: pushPlatform,
        pushTokenWait: const Duration(milliseconds: 20),
      );
      final stuck = Completer<void>();
      addTearDown(stuck.complete);
      unawaited(pushPlatform.runExclusive(() => stuck.future));

      final result = await repository.logout();

      expect(result, isA<TaskSuccess<void>>());
      expect(authNotifier.isAuthenticated, isFalse);
      verify(() => dataSource.logout(refreshToken: r1)).called(1);
    });
  });

  test('вход начинает новую сессию вкладки', () async {
    when(
      () => dataSource.login(
        login: any(named: 'login'),
        password: any(named: 'password'),
      ),
    ).thenAnswer(
      (_) async =>
          AuthTokenDto(accessToken: y1, refreshToken: ry, tokenType: 'bearer'),
    );
    final generationBefore = tokens.sessionGeneration;

    await repository.login(login: 'y@example.com', password: 'secret');

    expect(tokens.sessionGeneration, generationBefore + 1);
    expect(localStorage, {_accessKey: y1, _refreshKey: ry});
    expect(authNotifier.isAuthenticated, isTrue);
  });
}
