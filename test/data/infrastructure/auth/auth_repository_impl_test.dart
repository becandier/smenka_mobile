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
  late _MockAuthDataSource dataSource;
  late AuthTokenStorage tokens;
  late AuthStateNotifier authNotifier;
  late AuthRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    localStorage = {_accessKey: x1, _refreshKey: r1};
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
    dataSource = _MockAuthDataSource();
    when(
      () => dataSource.logout(refreshToken: any(named: 'refreshToken')),
    ).thenAnswer((_) async {});
    repository = AuthRepositoryImpl(
      dataSource: dataSource,
      tokenStorage: tokens,
      authNotifier: authNotifier,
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

  group('logout и web push', () {
    late PushDeviceStorage push;

    setUp(() async {
      push = PushDeviceStorage(prefs: await SharedPreferences.getInstance());
      when(
        () => dataSource.logout(
          refreshToken: any(named: 'refreshToken'),
          pushToken: any(named: 'pushToken'),
        ),
      ).thenAnswer((_) async {});
      repository = AuthRepositoryImpl(
        dataSource: dataSource,
        tokenStorage: tokens,
        authNotifier: authNotifier,
        pushDeviceStorage: push,
      );
    });

    test('передаёт push_token и забывает устройство, «Не сейчас» '
        'остаётся', () async {
      await push.saveDevice(id: 'device-1', token: 'fcm-token');
      await push.setDisabledByUser(disabled: true);
      final snoozed = DateTime.utc(2026, 12, 15);
      await push.snoozeBanner(snoozed);

      await repository.logout();

      verify(
        () => dataSource.logout(refreshToken: r1, pushToken: 'fcm-token'),
      ).called(1);
      expect(push.deviceId, isNull);
      expect(push.token, isNull);
      // Дефолт для следующего аккаунта — push включён.
      expect(push.isDisabledByUser, isFalse);
      expect(push.bannerSnoozedUntil, snoozed);
    });

    test('push включили в другой вкладке → токен перечитывается из '
        'localStorage', () async {
      // Эта вкладка закэшировала prefs без устройства; другая записала его.
      SharedPreferences.setMockInitialValues({
        'push_device_id': 'device-2',
        'push_device_token': 'fcm-token-2',
      });

      await repository.logout();

      verify(
        () => dataSource.logout(refreshToken: r1, pushToken: 'fcm-token-2'),
      ).called(1);
      expect(push.token, isNull);
    });

    test('устройства нет → push_token не отправляется', () async {
      await repository.logout();

      verify(() => dataSource.logout(refreshToken: r1)).called(1);
    });

    test('другая вкладка вошла другим аккаунтом → её устройство не '
        'трогаем', () async {
      localStorage
        ..[_accessKey] = y1
        ..[_refreshKey] = ry;
      await push.saveDevice(id: 'device-y', token: 'fcm-token');

      await repository.logout();

      verify(() => dataSource.logout(refreshToken: r1)).called(1);
      expect(push.deviceId, 'device-y');
      expect(push.token, 'fcm-token');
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
