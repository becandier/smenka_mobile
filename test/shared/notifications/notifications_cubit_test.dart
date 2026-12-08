import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smenka_mobile/core/constants/feature_statuses.dart';
import 'package:smenka_mobile/core/models/default_paginator.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/auth/models/_models.dart';
import 'package:smenka_mobile/data/domain/notification/_notification.dart';
import 'package:smenka_mobile/shared/notifications/_notifications.dart';

import '../../support/fake_app_foreground.dart';

class _MockNotificationRepository extends Mock
    implements NotificationRepository {}

AppNotification _notification({String id = 'n1', bool isRead = false}) =>
    AppNotification(
      id: id,
      type: 'test_assigned',
      title: 'Вам назначен тест',
      isRead: isRead,
      createdAt: DateTime.utc(2026, 7, 20),
    );

Task<DefaultPaginator<AppNotification>> _page(List<AppNotification> data) =>
    Task.success(
      DefaultPaginator<AppNotification>(
        hasMore: false,
        data: data,
        total: data.length,
      ),
    );

void main() {
  late _MockNotificationRepository repo;
  late AuthStateNotifier auth;
  late FakeAppForeground foreground;

  setUp(() {
    repo = _MockNotificationRepository();
    auth = AuthStateNotifier()..setState(const AuthState.authenticated());
    foreground = FakeAppForeground();
    when(
      () => repo.getUnreadCount(),
    ).thenAnswer((_) async => const Task<int>.success(0));
  });

  NotificationsCubit build() => NotificationsCubit(
    repository: repo,
    authNotifier: auth,
    foreground: foreground,
  );

  test('конструктор сразу грузит счётчик непрочитанных', () async {
    when(
      () => repo.getUnreadCount(),
    ).thenAnswer((_) async => const Task<int>.success(3));

    final cubit = build();
    await cubit.loadUnreadCount();

    expect(cubit.state.unreadCount, 3);
    await cubit.close();
  });

  test('сбой счётчика не роняет состояние — остаётся прежним', () async {
    when(() => repo.getUnreadCount()).thenAnswer(
      (_) async =>
          const Task<int>.failure(ApiException.network(message: 'нет сети')),
    );

    final cubit = build();
    await cubit.loadUnreadCount();

    expect(cubit.state.unreadCount, 0);
    await cubit.close();
  });

  test('loadFeed успех → лента заполнена', () async {
    when(
      () => repo.getNotifications(),
    ).thenAnswer((_) async => _page([_notification()]));

    final cubit = build();
    await cubit.loadFeed();

    expect(cubit.state.feed.status, FeatureStatus.success);
    expect(cubit.state.feed.data, hasLength(1));
    await cubit.close();
  });

  test(
    'markRead успех на непрочитанном → обновляет ленту и декрементит счётчик',
    () async {
      when(
        () => repo.getUnreadCount(),
      ).thenAnswer((_) async => const Task<int>.success(1));
      when(
        () => repo.getNotifications(),
      ).thenAnswer((_) async => _page([_notification()]));
      when(
        () => repo.markRead('n1'),
      ).thenAnswer((_) async => Task.success(_notification(isRead: true)));

      final cubit = build();
      await cubit.loadUnreadCount();
      expect(cubit.state.unreadCount, 1);

      await cubit.loadFeed();
      await cubit.markRead('n1');

      expect(cubit.state.feed.data.single.isRead, isTrue);
      expect(cubit.state.unreadCount, 0);
      verify(() => repo.markRead('n1')).called(1);
      await cubit.close();
    },
  );

  test(
    'markRead на уже прочитанном элементе — не дёргает репозиторий повторно',
    () async {
      when(
        () => repo.getNotifications(),
      ).thenAnswer((_) async => _page([_notification(isRead: true)]));

      final cubit = build();
      await cubit.loadFeed();
      await cubit.markRead('n1');

      verifyNever(() => repo.markRead(any()));
      await cubit.close();
    },
  );

  test('markAllRead успех → счётчик обнулён, все элементы прочитаны', () async {
    when(() => repo.getNotifications()).thenAnswer(
      (_) async => _page([_notification(), _notification(id: 'n2')]),
    );
    when(
      () => repo.markAllRead(),
    ).thenAnswer((_) async => const Task<int>.success(2));

    final cubit = build();
    await cubit.loadFeed();
    await cubit.markAllRead();

    expect(cubit.state.unreadCount, 0);
    expect(cubit.state.feed.data.every((n) => n.isRead), isTrue);
    expect(cubit.state.markingAllRead, isFalse);
    await cubit.close();
  });

  // checklist_notifications/mobile.md, «Тесты → Кубит».
  group('автообновление счётчика', () {
    const interval = NotificationsCubit.defaultPollInterval;

    test('на переднем плане — сразу и затем раз в 60 с', () {
      fakeAsync((async) {
        final cubit = build();
        async.flushMicrotasks();
        verify(() => repo.getUnreadCount()).called(1);

        async.elapse(interval - const Duration(seconds: 1));
        verifyNever(() => repo.getUnreadCount());

        async.elapse(const Duration(seconds: 1));
        verify(() => repo.getUnreadCount()).called(1);

        async.elapse(interval * 2);
        verify(() => repo.getUnreadCount()).called(2);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('стартовал в фоне — не опрашивает', () {
      fakeAsync((async) {
        foreground = FakeAppForeground(isForeground: false);
        final cubit = build();
        async.elapse(interval * 5);

        verifyNever(() => repo.getUnreadCount());
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('уход в фон останавливает таймер, возврат — немедленное '
        'обновление и снова раз в 60 с', () {
      fakeAsync((async) {
        final cubit = build();
        async.flushMicrotasks();
        verify(() => repo.getUnreadCount()).called(1);

        foreground.setForeground(value: false);
        async.elapse(interval * 5);
        verifyNever(() => repo.getUnreadCount());

        foreground.setForeground(value: true);
        async.flushMicrotasks();
        verify(() => repo.getUnreadCount()).called(1);

        async.elapse(interval);
        verify(() => repo.getUnreadCount()).called(1);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('ошибка опроса не сбрасывает счётчик', () {
      fakeAsync((async) {
        when(
          () => repo.getUnreadCount(),
        ).thenAnswer((_) async => const Task<int>.success(5));
        final cubit = build();
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 5);

        when(() => repo.getUnreadCount()).thenAnswer(
          (_) async => const Task<int>.failure(
            ApiException.server(message: 'Ошибка', code: 'INTERNAL_ERROR'),
          ),
        );
        async.elapse(interval);
        verify(() => repo.getUnreadCount()).called(2);
        expect(cubit.state.unreadCount, 5);

        when(() => repo.getUnreadCount()).thenAnswer(
          (_) async =>
              const Task<int>.failure(ApiException.network(message: 'сеть')),
        );
        async.elapse(interval);
        expect(cubit.state.unreadCount, 5);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('новое значение с сервера подхватывается тиком опроса', () {
      fakeAsync((async) {
        final cubit = build();
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 0);

        when(
          () => repo.getUnreadCount(),
        ).thenAnswer((_) async => const Task<int>.success(2));
        async.elapse(interval);
        expect(cubit.state.unreadCount, 2);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('без авторизации не опрашивает; вход — сразу загрузка; выход — '
        'стоп и сброс состояния', () {
      fakeAsync((async) {
        auth.setState(const AuthState.unauthenticated());
        final cubit = build();
        async.elapse(interval * 3);
        verifyNever(() => repo.getUnreadCount());

        when(
          () => repo.getUnreadCount(),
        ).thenAnswer((_) async => const Task<int>.success(4));
        auth.setState(const AuthState.authenticated());
        async.flushMicrotasks();
        verify(() => repo.getUnreadCount()).called(1);
        expect(cubit.state.unreadCount, 4);

        auth.setState(const AuthState.unauthenticated());
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 0);
        async.elapse(interval * 3);
        verifyNever(() => repo.getUnreadCount());

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('ответ опроса, ушедшего до «прочитать все», не возвращает '
        'старый счётчик', () {
      fakeAsync((async) {
        final pending = Completer<Task<int>>();
        when(() => repo.getUnreadCount()).thenAnswer((_) => pending.future);
        when(
          () => repo.markAllRead(),
        ).thenAnswer((_) async => const Task<int>.success(3));

        final cubit = build();
        async.flushMicrotasks();

        unawaited(cubit.markAllRead());
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 0);

        pending.complete(const Task<int>.success(3));
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 0);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('лента обновляется при возврате, только пока открыта', () {
      fakeAsync((async) {
        when(
          () => repo.getNotifications(
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((_) async => _page([_notification()]));

        final cubit = build();
        unawaited(cubit.openFeed());
        async.flushMicrotasks();
        verify(
          () => repo.getNotifications(limit: any(named: 'limit')),
        ).called(1);

        foreground.setForeground(value: false);
        async.flushMicrotasks();
        foreground.setForeground(value: true);
        async.flushMicrotasks();
        verify(
          () => repo.getNotifications(limit: any(named: 'limit')),
        ).called(1);

        // Периодический тик ленту не трогает — только счётчик.
        async.elapse(interval);
        verifyNever(
          () => repo.getNotifications(
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        );

        cubit.closeFeed();
        foreground.setForeground(value: false);
        async.flushMicrotasks();
        foreground.setForeground(value: true);
        async.flushMicrotasks();
        verifyNever(
          () => repo.getNotifications(
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        );

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    // Ревью №4: опрос ушёл до прочтения, сервер успел учесть прочтение —
    // ответ опроса уже уменьшен, и локальный декремент поверх него посчитал
    // бы уведомление дважды.
    test('гонка опроса с markRead не даёт двойного декремента', () {
      fakeAsync((async) {
        final pollResponses = <Completer<Task<int>>>[];
        when(() => repo.getUnreadCount()).thenAnswer((_) {
          final completer = Completer<Task<int>>();
          pollResponses.add(completer);
          return completer.future;
        });
        when(
          () => repo.getNotifications(limit: any(named: 'limit')),
        ).thenAnswer((_) async => _page([_notification()]));
        final markReadResponse = Completer<Task<AppNotification>>();
        when(
          () => repo.markRead('n1'),
        ).thenAnswer((_) => markReadResponse.future);

        final cubit = build();
        unawaited(cubit.openFeed());
        async.flushMicrotasks();
        pollResponses.single.complete(const Task<int>.success(3));
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 3);

        // Тик опроса: запрос ушёл, ответа ещё нет.
        async.elapse(interval);
        expect(pollResponses, hasLength(2));

        // Прочтение стартовало, сервер его учёл, опрос вернул уже 2.
        unawaited(cubit.markRead('n1'));
        async.flushMicrotasks();
        pollResponses.last.complete(const Task<int>.success(2));
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 3);

        markReadResponse.complete(Task.success(_notification(isRead: true)));
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 2);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    // Ревью №1: при возврате в приложение `loadFeed` получает 401, refresh
    // не проходит, интерцептор ставит `unauthenticated` — кубит чистится. Ответ
    // ленты приходит уже после сброса и не должен вернуть данные пользователя
    // A, которые пользователь B увидел бы после входа.
    test('ответ ленты из прошлой сессии не возвращает данные прошлого '
        'пользователя', () {
      fakeAsync((async) {
        final userAFeed = _notification(id: 'a1');
        final feedResponses =
            <Completer<Task<DefaultPaginator<AppNotification>>>>[];
        when(
          () => repo.getNotifications(limit: any(named: 'limit')),
        ).thenAnswer((_) {
          if (feedResponses.isEmpty) {
            feedResponses.add(Completer()..complete(_page([userAFeed])));
          } else {
            feedResponses.add(Completer());
          }
          return feedResponses.last.future;
        });

        final cubit = build();
        unawaited(cubit.openFeed());
        async.flushMicrotasks();
        expect(cubit.state.feed.data, [userAFeed]);

        // Возврат в приложение → обновление ленты, ответа ещё нет.
        foreground.setForeground(value: false);
        async.flushMicrotasks();
        foreground.setForeground(value: true);
        async.flushMicrotasks();
        expect(feedResponses, hasLength(2));

        // Refresh не прошёл → выход, состояние сброшено.
        auth.setState(const AuthState.unauthenticated());
        async.flushMicrotasks();
        expect(cubit.state.feed.data, isEmpty);

        feedResponses.last.complete(
          const Task.failure(
            ApiException.unauthorized(message: 'Нужна авторизация'),
          ),
        );
        async.flushMicrotasks();
        expect(cubit.state.feed.data, isEmpty);
        expect(cubit.state.feed.status, FeatureStatus.initial);

        // Вход пользователем B: до загрузки его ленты данных A нет.
        cubit.closeFeed();
        auth.setState(const AuthState.authenticated());
        async.flushMicrotasks();
        expect(cubit.state.feed.data, isEmpty);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('ответы прошлой сессии (лента, счётчик) не применяются после '
        'повторного входа', () {
      fakeAsync((async) {
        final countResponse = Completer<Task<int>>();
        final feedResponse =
            Completer<Task<DefaultPaginator<AppNotification>>>();
        when(
          () => repo.getUnreadCount(),
        ).thenAnswer((_) => countResponse.future);
        when(
          () => repo.getNotifications(limit: any(named: 'limit')),
        ).thenAnswer((_) => feedResponse.future);

        final cubit = build();
        unawaited(cubit.openFeed());
        async.flushMicrotasks();

        cubit.closeFeed();
        when(
          () => repo.getUnreadCount(),
        ).thenAnswer((_) async => const Task<int>.success(1));
        auth
          ..setState(const AuthState.unauthenticated())
          ..setState(const AuthState.authenticated());
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 1);

        // Запоздавшие ответы сессии пользователя A.
        countResponse.complete(const Task<int>.success(7));
        feedResponse.complete(_page([_notification(id: 'a1')]));
        async.flushMicrotasks();
        expect(cubit.state.unreadCount, 1);
        expect(cubit.state.feed.data, isEmpty);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('close останавливает опрос и освобождает источник', () {
      fakeAsync((async) {
        final cubit = build();
        async.flushMicrotasks();
        verify(() => repo.getUnreadCount()).called(1);

        unawaited(cubit.close());
        async
          ..flushMicrotasks()
          ..elapse(interval * 3);

        verifyNever(() => repo.getUnreadCount());
        expect(foreground.disposed, isTrue);
      });
    });
  });

  group('web push (web_push)', () {
    const interval = NotificationsCubit.defaultPollInterval;
    late StreamController<void> pushes;

    setUp(() => pushes = StreamController<void>.broadcast());
    tearDown(() => pushes.close());

    NotificationsCubit buildWithPush() => NotificationsCubit(
      repository: repo,
      authNotifier: auth,
      foreground: foreground,
      pushReceived: pushes.stream,
    );

    test('push при видимом окне → счётчик сразу, не дожидаясь опроса', () {
      fakeAsync((async) {
        final cubit = buildWithPush();
        async.flushMicrotasks();
        verify(() => repo.getUnreadCount()).called(1);

        when(
          () => repo.getUnreadCount(),
        ).thenAnswer((_) async => const Task<int>.success(4));
        pushes.add(null);
        async.elapse(NotificationsCubit.pushDebounce);

        verify(() => repo.getUnreadCount()).called(1);
        expect(cubit.state.unreadCount, 4);
        // До следующего тика опроса ещё далеко.
        async.elapse(interval - const Duration(seconds: 1));
        verifyNever(() => repo.getUnreadCount());

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('открытая лента обновляется по push', () {
      fakeAsync((async) {
        when(
          () => repo.getNotifications(
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((_) async => _page([_notification()]));
        final cubit = buildWithPush();
        unawaited(cubit.openFeed());
        async.flushMicrotasks();
        clearInteractions(repo);

        pushes.add(null);
        async.elapse(NotificationsCubit.pushDebounce);

        verify(
          () => repo.getNotifications(
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).called(1);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('пачка push → один запрос', () {
      fakeAsync((async) {
        final cubit = buildWithPush();
        async.flushMicrotasks();
        clearInteractions(repo);

        pushes
          ..add(null)
          ..add(null)
          ..add(null);
        async.elapse(NotificationsCubit.pushDebounce);

        verify(() => repo.getUnreadCount()).called(1);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('скрытая вкладка push пропускает — обновится при возврате', () {
      fakeAsync((async) {
        final cubit = buildWithPush();
        async.flushMicrotasks();
        foreground.setForeground(value: false);
        async.flushMicrotasks();
        clearInteractions(repo);

        pushes.add(null);
        async.elapse(NotificationsCubit.pushDebounce);

        verifyNever(() => repo.getUnreadCount());
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('без входа push счётчик не запрашивает', () {
      fakeAsync((async) {
        auth.setState(const AuthState.unauthenticated());
        final cubit = buildWithPush();
        async.flushMicrotasks();

        pushes.add(null);
        async.elapse(NotificationsCubit.pushDebounce);

        verifyNever(() => repo.getUnreadCount());
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('открытие по push: уведомления нет в ленте, isUnread → бейдж '
        'уменьшается', () async {
      when(
        () => repo.getUnreadCount(),
      ).thenAnswer((_) async => const Task<int>.success(2));
      when(
        () => repo.markRead('n9'),
      ).thenAnswer((_) async => Task.success(_notification(id: 'n9')));
      final cubit = buildWithPush();
      await cubit.loadUnreadCount();

      await cubit.markRead('n9', isUnread: true);

      verify(() => repo.markRead('n9')).called(1);
      expect(cubit.state.unreadCount, 1);
      await cubit.close();
    });
  });
}
