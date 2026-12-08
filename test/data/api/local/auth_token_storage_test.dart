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
      final r1 = testJwt('user-x', 'r1');
      final r2 = testJwt('user-x', 'r2');
      final r3 = testJwt('user-x', 'r3');
      final ry = testJwt('user-y', 'r1');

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
          final storage = await storageWith(x1, r1);

          storageNowHolds(x2, r2);

          expect(await storage.reload(), TokenReloadResult.synced);
          expect(storage.accessToken, x2);
          expect(storage.refreshToken, r2);
        },
      );

      test('другая вкладка вышла — кэш пуст', () async {
        final storage = await storageWith(x1, r1);

        storageNowHolds(null, null);

        expect(await storage.reload(), TokenReloadResult.synced);
        expect(storage.hasTokens, isFalse);
      });

      test(
        'пара другого пользователя — foreignSession, кэш не тронут',
        () async {
          final storage = await storageWith(x1, r1);

          storageNowHolds(y1, ry);

          expect(await storage.reload(), TokenReloadResult.foreignSession);
          expect(storage.accessToken, x1);
          expect(storage.refreshToken, r1);
        },
      );

      test('нечитаемый токен считается чужим', () async {
        final storage = await storageWith(x1, r1);

        storageNowHolds('opaque', r2);

        expect(await storage.reload(), TokenReloadResult.foreignSession);
        expect(storage.accessToken, x1);
      });

      test('вкладка без сессии чужую пару не подхватывает', () async {
        final storage = await storageWith(null, null);

        storageNowHolds(x1, r1);

        expect(await storage.reload(), TokenReloadResult.foreignSession);
        expect(storage.hasTokens, isFalse);
      });

      test('сбой чтения оставляет кэш', () async {
        final storage = await storageWith(x1, r1);

        when(
          () => secure.read(key: _accessKey),
        ).thenThrow(Exception('storage error'));

        expect(await storage.reload(), TokenReloadResult.keptCache);
        expect(storage.accessToken, x1);
        expect(storage.refreshToken, r1);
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
        final storage = await storageWith(x1, r1);
        when(
          () => secure.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenThrow(Exception('QuotaExceededError'));

        await expectLater(
          storage.saveTokens(accessToken: x2, refreshToken: r2),
          throwsException,
        );

        expect(await storage.reload(), TokenReloadResult.keptCache);
        expect(storage.accessToken, x2);
        expect(storage.refreshToken, r2);

        // Запись снова работает — хранилище опять источник правды.
        when(
          () => secure.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenAnswer((_) async {});
        await storage.saveTokens(accessToken: x2, refreshToken: r2);
        storageNowHolds(testJwt('user-x', '3'), r3);

        expect(await storage.reload(), TokenReloadResult.synced);
        expect(storage.refreshToken, r3);
      });

      test(
        'удаление не удалось → reload не возвращает вышедшую сессию',
        () async {
          final storage = await storageWith(x1, r1);
          when(
            () => secure.delete(key: any(named: 'key')),
          ).thenThrow(Exception('storage error'));

          await expectLater(storage.clearTokens(), throwsException);

          expect(await storage.reload(), TokenReloadResult.keptCache);
          expect(storage.hasTokens, isFalse);
        },
      );

      test('кэш сменился, пока шло чтение, — не перезаписывается', () async {
        final storage = await storageWith(x1, r1);
        final gate = Completer<String?>();
        when(() => secure.read(key: _accessKey)).thenAnswer((_) => gate.future);

        final reload = storage.reload();
        // Пока reload ждёт хранилище, эта вкладка ротировала пару.
        await storage.saveTokens(accessToken: x2, refreshToken: r2);
        gate.complete(x1);

        expect(await reload, TokenReloadResult.keptCache);
        expect(storage.accessToken, x2);
        expect(storage.refreshToken, r2);
      });

      // Повторное ревью авторизации, п.3.
      test('хранилище без access считается пустым, даже если там refresh '
          'другого пользователя', () async {
        final storage = await storageWith(x1, r1);

        storageNowHolds(null, ry);

        expect(await storage.reload(), TokenReloadResult.synced);
        expect(storage.accessToken, isNull);
        expect(storage.refreshToken, isNull);
      });

      test('access без refresh — пара как раз пишется, кэш остаётся', () async {
        final storage = await storageWith(x1, r1);

        storageNowHolds(x2, null);

        expect(await storage.reload(), TokenReloadResult.keptCache);
        expect(storage.accessToken, x1);
        expect(storage.refreshToken, r1);
      });

      test('refresh другого пользователя — foreignSession', () async {
        final storage = await storageWith(x1, r1);

        storageNowHolds(x2, ry);

        expect(await storage.reload(), TokenReloadResult.foreignSession);
        expect(storage.accessToken, x1);
        expect(storage.refreshToken, r1);
      });

      test('нечитаемый refresh считается чужим', () async {
        final storage = await storageWith(x1, r1);

        storageNowHolds(x2, 'opaque');

        expect(await storage.reload(), TokenReloadResult.foreignSession);
        expect(storage.refreshToken, r1);
      });
    });

    // Повторное ревью авторизации, п.1: на web `write` асинхронный (ключ и
    // шифрование, затем `setItem`), а `delete` — синхронный `removeItem`.
    group('очередь мутаций хранилища', () {
      final x1 = testJwt('user-x', '1');
      final x2 = testJwt('user-x', '2');
      final r1 = testJwt('user-x', 'r1');
      final r2 = testJwt('user-x', 'r2');
      late Map<String, String> store;
      late Completer<void> writeGate;
      late Completer<void> writeStarted;

      setUp(() {
        store = {_accessKey: x1, _refreshKey: r1};
        writeGate = Completer<void>();
        writeStarted = Completer<void>();
        when(
          () => secure.read(key: any(named: 'key')),
        ).thenAnswer((inv) async => store[inv.namedArguments[#key] as String]);
        when(
          () => secure.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenAnswer((inv) async {
          if (!writeStarted.isCompleted) writeStarted.complete();
          await writeGate.future;
          await Future<void>.delayed(Duration.zero);
          store[inv.namedArguments[#key] as String] =
              inv.namedArguments[#value] as String;
        });
        when(() => secure.delete(key: any(named: 'key'))).thenAnswer((
          inv,
        ) async {
          store.remove(inv.namedArguments[#key] as String);
        });
      });

      Future<AuthTokenStorage> openTab() async {
        final (storage, _) = await buildStorage({});
        await storage.init();
        return storage;
      }

      test('выход во время записи пары → ключи удаляются после неё, пара не '
          'остаётся', () async {
        final storage = await openTab();

        final save = storage.saveTokens(accessToken: x2, refreshToken: r2);
        await writeStarted.future;
        final clear = storage.clearTokens();
        // Вкладка вышла сразу, не дожидаясь записи.
        expect(storage.hasTokens, isFalse);
        writeGate.complete();
        await save;
        await clear;

        expect(store, isEmpty);
        expect(storage.hasTokens, isFalse);
      });

      test('readStoredSubject ждёт свои мутации: после выхода — null, а не '
          'стираемая пара', () async {
        final storage = await openTab();
        final save = storage.saveTokens(accessToken: x2, refreshToken: r2);
        await writeStarted.future;
        final clear = storage.clearTokens();

        final subject = storage.readStoredSubject();
        writeGate.complete();
        await save;
        await clear;

        expect(await subject, isNull);
        expect(await openTab().then((tab) => tab.readStoredSubject()), isNull);
      });

      test('readStoredSubject: sub пары в хранилище, кэш не меняет', () async {
        final storage = await openTab();
        store
          ..[_accessKey] = testJwt('user-y', '1')
          ..[_refreshKey] = testJwt('user-y', 'r1');

        expect(await storage.readStoredSubject(), 'user-y');
        expect(storage.accessToken, x1);
      });

      test('пока мутация идёт, reload не трогает кэш', () async {
        final storage = await openTab();

        final save = storage.saveTokens(accessToken: x2, refreshToken: r2);
        await writeStarted.future;

        expect(await storage.reload(), TokenReloadResult.keptCache);
        expect(storage.accessToken, x2);
        writeGate.complete();
        await save;
        expect(await storage.reload(), TokenReloadResult.synced);
        expect(store, {_accessKey: x2, _refreshKey: r2});
      });

      test('сбой записи не останавливает очередь', () async {
        final storage = await openTab();
        when(
          () => secure.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenThrow(Exception('QuotaExceededError'));

        final save = storage.saveTokens(accessToken: x2, refreshToken: r2);
        final clear = storage.clearTokens();

        await expectLater(save, throwsException);
        await clear;
        expect(store, isEmpty);
        expect(await storage.reload(), TokenReloadResult.synced);
      });

      group('removeStalePair', () {
        test('стирает пару, которую никто не сменил', () async {
          final storage = await openTab();

          await storage.removeStalePair(accessToken: x1, refreshToken: r1);

          expect(store, isEmpty);
        });

        test('стёртая мёртвая пара — конец сессии в браузере: событие с её '
            'sub', () async {
          final storage = await openTab();
          final ended = <String?>[];
          final subscription = storage.sessionEnded.listen(ended.add);
          addTearDown(subscription.cancel);

          await storage.removeStalePair(accessToken: x1, refreshToken: r1);
          await pumpEventQueue();

          expect(ended, ['user-x']);
        });

        test('пару, записанную за это время другой вкладкой, не '
            'трогает', () async {
          final storage = await openTab();
          store
            ..[_accessKey] = x2
            ..[_refreshKey] = r2;

          final ended = <String?>[];
          final subscription = storage.sessionEnded.listen(ended.add);
          addTearDown(subscription.cancel);

          await storage.removeStalePair(accessToken: x1, refreshToken: r1);
          await pumpEventQueue();

          expect(store, {_accessKey: x2, _refreshKey: r2});
          expect(ended, isEmpty);
        });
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

      test('конец сессии в браузере: clearTokens шлёт sub, forgetSession — '
          'нет', () async {
        final (storage, _) = await buildStorage({});
        await storage.init();
        final ended = <String?>[];
        final subscription = storage.sessionEnded.listen(ended.add);
        addTearDown(subscription.cancel);
        final access = testJwt('user-a', '1');
        final refresh = testJwt('user-a', 'r1');

        await storage.beginSession(accessToken: access, refreshToken: refresh);
        storage.forgetSession();
        await pumpEventQueue();
        expect(ended, isEmpty);

        await storage.beginSession(accessToken: access, refreshToken: refresh);
        await storage.clearTokens();
        await pumpEventQueue();
        expect(ended, ['user-a']);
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
