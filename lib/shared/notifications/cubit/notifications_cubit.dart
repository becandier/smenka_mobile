import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';
import 'package:smenka_mobile/core/bloc/pagination_mixin.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/services/app_foreground.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/notification/_notification.dart';
import 'package:smenka_mobile/shared/notifications/cubit/notifications_state.dart';

/// Центр уведомлений — глобальный кубит уровня приложения (по образцу
/// `AuthCubit`, см. `lib/shared/auth/`), а НЕ кубит одной страницы: счётчик
/// непрочитанных нужен в аппбаре всех 4 табов шелла одновременно, а лента
/// (`NotificationsPage`) переиспользует тот же инстанс, чтобы `read`/
/// `read-all` сразу отражались в бейдже без повторного похода за счётчиком.
///
/// Счётчик обновляется сам (`checklist_notifications`): раз в
/// [defaultPollInterval], пока пользователь авторизован и приложение на
/// переднем плане ([AppForegroundSource]), и сразу при возврате в
/// приложение. В фоне и без авторизации опроса нет. Push пока нет, поэтому
/// это единственный способ увидеть новое уведомление, не перезаходя в
/// приложение.
///
/// Независим от других кубитов (см. конвенции проекта) — только
/// [NotificationRepository], доменный [AuthStateNotifier] и платформенный
/// [AppForegroundSource].
class NotificationsCubit extends Cubit<NotificationsState>
    with PaginationMixin<NotificationsState> {
  NotificationsCubit({
    required NotificationRepository repository,
    required AuthStateNotifier authNotifier,
    AppForegroundSource? foreground,
    Stream<void>? pushReceived,
    Duration pollInterval = defaultPollInterval,
  }) : _repository = repository,
       _authNotifier = authNotifier,
       _foreground = foreground ?? createAppForegroundSource(),
       _pollInterval = pollInterval,
       super(const NotificationsState()) {
    _foregroundSubscription = _foreground.changes.listen((_) => _syncPolling());
    // Пачка push (несколько уведомлений разом) — один запрос, а не по
    // запросу на каждый.
    _pushSubscription = pushReceived
        ?.debounceTime(pushDebounce)
        .listen((_) => _onPushReceived());
    _authNotifier.addListener(_onAuthChanged);
    // Первый запрос счётчика — сразу (бейдж на всех табах). Полная лента
    // лениво грузится при открытии `NotificationsPage` (см. [openFeed]) —
    // не тратим сеть на экран, который пользователь может не открыть.
    _syncPolling();
  }

  /// Период опроса счётчика (ТЗ `checklist_notifications`: раз в 60 с).
  static const defaultPollInterval = Duration(seconds: 60);

  /// Окно склейки push, пришедших пачкой (`web_push`).
  static const pushDebounce = Duration(milliseconds: 300);

  final NotificationRepository _repository;
  final AuthStateNotifier _authNotifier;
  final AppForegroundSource _foreground;
  final Duration _pollInterval;

  StreamSubscription<bool>? _foregroundSubscription;
  StreamSubscription<void>? _pushSubscription;
  Timer? _pollTimer;

  /// Сколько экземпляров ленты сейчас открыто ([openFeed]/[closeFeed]).
  /// Лента обновляется при возврате в приложение, только если она открыта.
  int _openFeeds = 0;

  /// Поколение счётчика: растёт до и после локального изменения
  /// (`read`/`read-all`) и при смене сессии. Ответ опроса, начатого раньше,
  /// отбрасывается: сервер мог уже учесть прочтение, и локальный декремент
  /// поверх такого ответа посчитал бы уведомление дважды, а ответ до
  /// прочтения на минуту «воскресил» бы его.
  int _unreadEpoch = 0;

  /// Сессия авторизации: растёт при каждой смене состояния входа. Ответы
  /// ленты, счётчика и read-операций, начатых в прошлой сессии, не
  /// применяются — иначе ответ, пришедший после выхода (например, 401 при
  /// обновлении ленты), вернул бы в состояние данные прошлого пользователя.
  int _session = 0;

  bool get _shouldPoll =>
      _authNotifier.isAuthenticated && _foreground.isForeground;

  /// Приводит таймер в соответствие с авторизацией и передним планом.
  /// Переход в «опрашиваем» (старт, вход, возврат в приложение) — сразу
  /// запрос счётчика и, если лента открыта, её обновление.
  void _syncPolling() {
    if (isClosed) return;
    if (!_shouldPoll) {
      _stopPolling();
      return;
    }
    if (_pollTimer != null) return;

    _pollTimer = Timer.periodic(_pollInterval, (_) => loadUnreadCount());
    unawaited(loadUnreadCount());
    if (_openFeeds > 0) unawaited(loadFeed());
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Любая смена входа (выход, вход, в т.ч. другим пользователем) — новая
  /// сессия: глобальный кубит переживает logout, поэтому состояние
  /// сбрасывается, а запросы прошлой сессии отбрасываются по [_session].
  void _onAuthChanged() {
    if (isClosed) return;
    _session++;
    _unreadEpoch++;
    emit(const NotificationsState());
    _syncPolling();
  }

  /// Push пришёл, пока окно видно (`web_push`): Firebase SDK переслал его
  /// приложению вместо показа. Счётчик и открытую ленту обновляем сразу, не
  /// дожидаясь опроса. SDK рассылает push всем вкладкам, поэтому скрытые
  /// пропускают его — как и опрос, они обновятся при возврате.
  void _onPushReceived() {
    if (isClosed || !_shouldPoll) return;
    unawaited(loadUnreadCount());
    if (_openFeeds > 0) unawaited(loadFeed());
  }

  Future<void> loadUnreadCount() async {
    final session = _session;
    final epoch = _unreadEpoch;
    final result = await _repository.getUnreadCount();
    if (isClosed || session != _session || epoch != _unreadEpoch) return;
    result.fold(
      onSuccess: (count) => emit(state.copyWith(unreadCount: count)),
      // Сбой обновления счётчика не критичен — оставляем прежнее значение,
      // следующий тик опроса/pull-to-refresh попробует снова.
      onFailure: (_) {},
    );
  }

  /// Лента открыта: грузит её и включает обновление при возврате в
  /// приложение. Пара к [closeFeed] — вызывается из `NotificationsPage`.
  Future<void> openFeed() {
    _openFeeds++;
    return loadFeed();
  }

  /// Лента закрыта — при возврате в приложение её больше не обновляем.
  void closeFeed() {
    if (_openFeeds > 0) _openFeeds--;
  }

  Future<void> loadFeed({bool isRefresh = true}) {
    final session = _session;
    return fetchPaginated(
      getSection: (s) => s.feed,
      updateState: (s, section) => s.copyWith(feed: section),
      fetch: (page, perPage) => _repository.getNotifications(
        limit: perPage,
        offset: (page - 1) * perPage,
      ),
      isRefresh: isRefresh,
      isStale: () => isClosed || session != _session,
    );
  }

  /// Помечает уведомление прочитанным (по тапу) и синхронно обновляет ленту
  /// + бейдж, если уведомление было непрочитанным.
  ///
  /// [isUnread] — статус от вызывающего, когда уведомления нет в
  /// загруженной ленте (открытие по push, `web_push`): `true` уменьшит бейдж
  /// после успеха. Если уведомление в ленте, статус берётся оттуда.
  Future<void> markRead(String notificationId, {bool isUnread = false}) async {
    final current = state.feed.data.where((n) => n.id == notificationId);
    final wasUnread = current.isNotEmpty ? !current.first.isRead : isUnread;
    if (current.isNotEmpty && !wasUnread) return;

    final session = _session;
    // До запроса: опрос, ушедший раньше, может вернуть уже уменьшенный
    // сервером счётчик, и декремент ниже посчитал бы прочтение дважды.
    if (wasUnread) _unreadEpoch++;
    final result = await _repository.markRead(notificationId);
    if (isClosed || session != _session) return;
    result.fold(
      onSuccess: (updated) {
        // После: опрос, начатый пока шло прочтение, мог застать сервер до
        // него.
        if (wasUnread) _unreadEpoch++;
        final data = [
          for (final n in state.feed.data)
            if (n.id == updated.id) updated else n,
        ];
        emit(
          state.copyWith(
            feed: state.feed.copyWith(data: data),
            unreadCount: wasUnread
                ? (state.unreadCount - 1).clamp(0, 1 << 30)
                : state.unreadCount,
          ),
        );
      },
      // Ошибку не показываем отдельным тостом — не критично, пользователь
      // всё равно перейдёт по уведомлению; повторный pull-to-refresh
      // подтянет актуальный статус.
      onFailure: (_) {},
    );
  }

  Future<void> markAllRead() async {
    if (state.markingAllRead) return;
    emit(state.copyWith(markingAllRead: true));

    final session = _session;
    _unreadEpoch++;
    final result = await _repository.markAllRead();
    if (isClosed || session != _session) return;
    result.fold(
      onSuccess: (_) {
        _unreadEpoch++;
        final data = [
          for (final n in state.feed.data) n.copyWith(isRead: true),
        ];
        emit(
          state.copyWith(
            feed: state.feed.copyWith(data: data),
            unreadCount: 0,
            markingAllRead: false,
          ),
        );
      },
      onFailure: (_) => emit(state.copyWith(markingAllRead: false)),
    );
  }

  @override
  Future<void> close() async {
    _stopPolling();
    _authNotifier.removeListener(_onAuthChanged);
    // Источник освобождается синхронно, до первого await: отписка от
    // платформы не должна зависеть от того, когда досчитается cancel.
    _foreground.dispose();
    await _foregroundSubscription?.cancel();
    await _pushSubscription?.cancel();
    return super.close();
  }
}
