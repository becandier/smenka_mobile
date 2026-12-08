import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/data/api/local/auth_token_storage.dart';

import '../../../support/test_jwt.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

const _accessKey = 'auth_access_token';
const _refreshKey = 'auth_refresh_token';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSecureStorage secure;

  setUp(() {
    secure = _MockSecureStorage();
    // По умолчанию secure storage пуст и операции записи/удаления успешны.
    when(
      () => secure.read(key: any(named: 'key')),
    ).thenAnswer((_) async => null);
    when(
      () => secure.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
    when(() => secure.delete(key: any(named: 'key'))).thenAnswer((_) async {});
  });

  Future<(AuthTokenStorage, SharedPreferences)> buildStorage(
    Map<String, Object> prefsValues,
  ) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    final prefs = await SharedPreferences.getInstance();
    return (AuthTokenStorage(prefs: prefs, secureStorage: secure), prefs);
  }

  group('AuthTokenStorage', () {
    test('init читает токены из secure storage в кэш', () async {
      when(() => secure.read(key: _accessKey)).thenAnswer((_) async => 'A');
      when(() => secure.read(key: _refreshKey)).thenAnswer((_) async => 'R');

      final (storage, _) = await buildStorage({});
      await storage.init();

      expect(storage.accessToken, 'A');
      expect(storage.refreshToken, 'R');
      expect(storage.hasTokens, isTrue);
    });

    test('hasTokens=false когда хранилища пусты', () async {
      final (storage, _) = await buildStorage({});
      await storage.init();

      expect(storage.hasTokens, isFalse);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
    });

    test('saveTokens пишет в secure storage и обновляет кэш', () async {
      final (storage, _) = await buildStorage({});
      await storage.init();

      await storage.saveTokens(accessToken: 'A', refreshToken: 'R');

      expect(storage.accessToken, 'A');
      expect(storage.refreshToken, 'R');
      expect(storage.hasTokens, isTrue);
      verify(() => secure.write(key: _accessKey, value: 'A')).called(1);
      verify(() => secure.write(key: _refreshKey, value: 'R')).called(1);
    });

    test('clearTokens чистит кэш и secure storage', () async {
      when(() => secure.read(key: _accessKey)).thenAnswer((_) async => 'A');
      when(() => secure.read(key: _refreshKey)).thenAnswer((_) async => 'R');

      final (storage, _) = await buildStorage({});
      await storage.init();
      await storage.clearTokens();

      expect(storage.hasTokens, isFalse);
      expect(storage.accessToken, isNull);
      verify(() => secure.delete(key: _accessKey)).called(1);
      verify(() => secure.delete(key: _refreshKey)).called(1);
    });

    test('миграция: токены из SharedPreferences переносятся в secure storage '
        'и удаляются из открытого хранилища', () async {
      final (storage, prefs) = await buildStorage({
        _accessKey: 'legacyA',
        _refreshKey: 'legacyR',
      });

      await storage.init();

      // Сессия сохранена — пользователь не разлогинен.
      expect(storage.accessToken, 'legacyA');
      expect(storage.refreshToken, 'legacyR');
      expect(storage.hasTokens, isTrue);

      // Перенесены в secure storage.
      verify(() => secure.write(key: _accessKey, value: 'legacyA')).called(1);
      verify(() => secure.write(key: _refreshKey, value: 'legacyR')).called(1);

      // В открытом SharedPreferences токенов больше нет.
      expect(prefs.getString(_accessKey), isNull);
      expect(prefs.getString(_refreshKey), isNull);
    });

    test('не мигрирует, если secure storage уже содержит токены', () async {
      when(
        () => secure.read(key: _accessKey),
      ).thenAnswer((_) async => 'secureA');
      when(
        () => secure.read(key: _refreshKey),
      ).thenAnswer((_) async => 'secureR');

      final (storage, prefs) = await buildStorage({
        _accessKey: 'legacyA',
        _refreshKey: 'legacyR',
      });

      await storage.init();

      expect(storage.accessToken, 'secureA');
      expect(storage.refreshToken, 'secureR');
      verifyNever(() => secure.write(key: _accessKey, value: 'legacyA'));
      // Открытый плейнтекст всё равно вычищается (defense-in-depth).
      expect(prefs.getString(_accessKey), isNull);
    });

    test('частичная legacy-пара не мигрируется', () async {
      final (storage, _) = await buildStorage({_accessKey: 'onlyAccess'});

      await storage.init();

      expect(storage.hasTokens, isFalse);
      verifyNever(() => secure.write(key: _accessKey, value: 'onlyAccess'));
    });

    test('init идемпотентен', () async {
      when(() => secure.read(key: _accessKey)).thenAnswer((_) async => 'A');
      when(() => secure.read(key: _refreshKey)).thenAnswer((_) async => 'R');

      final (storage, _) = await buildStorage({});
      await storage.init();
      await storage.init();

      // Чтение secure storage не повторяется на втором init.
      verify(() => secure.read(key: _accessKey)).called(1);
    });

    test('clearTokens вычищает legacy-токены из SharedPreferences', () async {
      when(() => secure.read(key: _accessKey)).thenAnswer((_) async => 'A');
      when(() => secure.read(key: _refreshKey)).thenAnswer((_) async => 'R');

      final (storage, prefs) = await buildStorage({
        _accessKey: 'legacyA',
        _refreshKey: 'legacyR',
      });
      await storage.init();
      await storage.clearTokens();

      expect(storage.hasTokens, isFalse);
      expect(prefs.getString(_accessKey), isNull);
      expect(prefs.getString(_refreshKey), isNull);
    });

    test('сбой записи в secure storage при миграции НЕ теряет сессию '
        'и оставляет legacy для повторной попытки', () async {
      when(
        () => secure.write(key: _accessKey, value: 'legacyA'),
      ).thenThrow(Exception('keystore unavailable'));

      final (storage, prefs) = await buildStorage({
        _accessKey: 'legacyA',
        _refreshKey: 'legacyR',
      });

      // init не бросает исключение (не роняет запуск приложения).
      await storage.init();

      // Сессия сохранена из legacy-кэша.
      expect(storage.accessToken, 'legacyA');
      expect(storage.hasTokens, isTrue);
      // Плейнтекст остаётся для повторной миграции при следующем старте.
      expect(prefs.getString(_accessKey), 'legacyA');
      expect(prefs.getString(_refreshKey), 'legacyR');
    });

    test('сбой чтения secure storage не роняет init (нет токенов)', () async {
      when(
        () => secure.read(key: _accessKey),
      ).thenThrow(Exception('keychain error'));

      final (storage, _) = await buildStorage({});
      await storage.init();

      expect(storage.hasTokens, isFalse);
    });

    // checklist_notifications, ревью №2 и ревью авторизации: на web secure
    // storage — общий для вкладок localStorage, кэш у вкладки свой.
    group('reload', () {
      final x1 = testJwt('user-x', '1');
      final x2 = testJwt('user-x', '2');
      final y1 = testJwt('user-y', '1');

      Future<AuthTokenStorage> storageWith(
        String? access,
        String? refresh,
      ) async {
        when(
          () => secure.read(key: _accessKey),
        ).thenAnswer((_) async => access);
        when(
          () => secure.read(key: _refreshKey),
        ).thenAnswer((_) async => refresh);
        final (storage, _) = await buildStorage({});
        await storage.init();
        return storage;
      }

      void storageNowHolds(String? access, String? refresh) {
        when(
          () => secure.read(key: _accessKey),
        ).thenAnswer((_) async => access);
        when(
          () => secure.read(key: _refreshKey),
        ).thenAnswer((_) async => refresh);
      }

      test(
        'подхватывает пару того же пользователя от другой вкладки',
        () async {
          final storage = await storageWith(x1, 'R1');

          storageNowHolds(x2, 'R2');

          expect(await storage.reload(), TokenReloadResult.synced);
          expect(storage.accessToken, x2);
          expect(storage.refreshToken, 'R2');
        },
      );

      test('другая вкладка вышла — кэш пуст', () async {
        final storage = await storageWith(x1, 'R1');

        storageNowHolds(null, null);

        expect(await storage.reload(), TokenReloadResult.synced);
        expect(storage.hasTokens, isFalse);
      });

      test(
        'пара другого пользователя — foreignSession, кэш не тронут',
        () async {
          final storage = await storageWith(x1, 'R1');

          storageNowHolds(y1, 'RY');

          expect(await storage.reload(), TokenReloadResult.foreignSession);
          expect(storage.accessToken, x1);
          expect(storage.refreshToken, 'R1');
        },
      );

      test('нечитаемый токен считается чужим', () async {
        final storage = await storageWith(x1, 'R1');

        storageNowHolds('opaque', 'R2');

        expect(await storage.reload(), TokenReloadResult.foreignSession);
        expect(storage.accessToken, x1);
      });

      test('вкладка без сессии чужую пару не подхватывает', () async {
        final storage = await storageWith(null, null);

        storageNowHolds(x1, 'R1');

        expect(await storage.reload(), TokenReloadResult.foreignSession);
        expect(storage.hasTokens, isFalse);
      });

      test('сбой чтения оставляет кэш', () async {
        final storage = await storageWith(x1, 'R1');

        when(
          () => secure.read(key: _accessKey),
        ).thenThrow(Exception('storage error'));

        expect(await storage.reload(), TokenReloadResult.keptCache);
        expect(storage.accessToken, x1);
        expect(storage.refreshToken, 'R1');
      });

      test('legacy-фолбэк (перенос не удался) — кэш не затирается', () async {
        when(
          () => secure.write(key: _accessKey, value: 'legacyA'),
        ).thenThrow(Exception('keystore unavailable'));
        final (storage, _) = await buildStorage({
          _accessKey: 'legacyA',
          _refreshKey: 'legacyR',
        });
        await storage.init();

        expect(await storage.reload(), TokenReloadResult.keptCache);
        expect(storage.accessToken, 'legacyA');
        expect(storage.refreshToken, 'legacyR');
      });

      // Ревью авторизации, S5: запись новой пары не удалась (квота
      // localStorage) — хранилище держит пару, refresh которой сервер уже
      // отозвал. Откат кэша на неё разлогинил бы на следующем 401.
      test('запись не удалась → кэш — источник правды до следующей '
          'успешной записи', () async {
        final storage = await storageWith(x1, 'R1');
        when(
          () => secure.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenThrow(Exception('QuotaExceededError'));

        await expectLater(
          storage.saveTokens(accessToken: x2, refreshToken: 'R2'),
          throwsException,
        );

        expect(await storage.reload(), TokenReloadResult.keptCache);
        expect(storage.accessToken, x2);
        expect(storage.refreshToken, 'R2');

        // Запись снова работает — хранилище опять источник правды.
        when(
          () => secure.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenAnswer((_) async {});
        await storage.saveTokens(accessToken: x2, refreshToken: 'R2');
        storageNowHolds(testJwt('user-x', '3'), 'R3');

        expect(await storage.reload(), TokenReloadResult.synced);
        expect(storage.refreshToken, 'R3');
      });

      test(
        'удаление не удалось → reload не возвращает вышедшую сессию',
        () async {
          final storage = await storageWith(x1, 'R1');
          when(
            () => secure.delete(key: any(named: 'key')),
          ).thenThrow(Exception('storage error'));

          await expectLater(storage.clearTokens(), throwsException);

          expect(await storage.reload(), TokenReloadResult.keptCache);
          expect(storage.hasTokens, isFalse);
        },
      );

      test('кэш сменился, пока шло чтение, — не перезаписывается', () async {
        final storage = await storageWith(x1, 'R1');
        final gate = Completer<String?>();
        when(() => secure.read(key: _accessKey)).thenAnswer((_) => gate.future);

        final reload = storage.reload();
        // Пока reload ждёт хранилище, эта вкладка ротировала пару.
        await storage.saveTokens(accessToken: x2, refreshToken: 'R2');
        gate.complete(x1);

        expect(await reload, TokenReloadResult.keptCache);
        expect(storage.accessToken, x2);
        expect(storage.refreshToken, 'R2');
      });
    });

    group('сессия вкладки', () {
      test('поколение растёт при входе, выходе и сбросе чужой сессии, но не '
          'при ротации', () async {
        final (storage, _) = await buildStorage({});
        await storage.init();
        final start = storage.sessionGeneration;

        await storage.beginSession(accessToken: 'A1', refreshToken: 'R1');
        expect(storage.sessionGeneration, start + 1);

        await storage.saveTokens(accessToken: 'A2', refreshToken: 'R2');
        expect(storage.sessionGeneration, start + 1);

        await storage.clearTokens();
        expect(storage.sessionGeneration, start + 2);

        storage.forgetSession();
        expect(storage.sessionGeneration, start + 3);
      });

      test('beginSession пишет пару, как saveTokens', () async {
        final (storage, _) = await buildStorage({});
        await storage.init();

        await storage.beginSession(accessToken: 'A', refreshToken: 'R');

        expect(storage.accessToken, 'A');
        expect(storage.refreshToken, 'R');
        verify(() => secure.write(key: _accessKey, value: 'A')).called(1);
        verify(() => secure.write(key: _refreshKey, value: 'R')).called(1);
      });

      test('forgetSession чистит только кэш вкладки', () async {
        when(() => secure.read(key: _accessKey)).thenAnswer((_) async => 'A');
        when(() => secure.read(key: _refreshKey)).thenAnswer((_) async => 'R');
        final (storage, _) = await buildStorage({});
        await storage.init();

        storage.forgetSession();

        expect(storage.hasTokens, isFalse);
        verifyNever(() => secure.delete(key: any(named: 'key')));
      });
    });
  });
}
