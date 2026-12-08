import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:smenka_mobile/core/services/page_visibility/page_visibility.dart';

/// Источник сигнала «приложение на переднем плане» для фоновых опросов
/// (`checklist_notifications`: счётчик непрочитанных).
///
/// Абстракция нужна, чтобы кубиты не зависели от `WidgetsBinding` напрямую:
/// в тестах подставляется управляемая реализация.
abstract interface class AppForegroundSource {
  /// Текущее состояние: `true` — пользователь видит приложение.
  bool get isForeground;

  /// Изменения [isForeground]. Шлёт значение только при реальной смене
  /// состояния (без повторов).
  Stream<bool> get changes;

  /// Отписывается от платформы и закрывает [changes].
  void dispose();
}

/// Источник переднего плана для текущей платформы: на web — Page Visibility
/// API документа ([PageVisibilityForegroundSource]), на native —
/// [LifecycleAppForegroundSource].
///
/// Почему на web не жизненный цикл: движок Flutter стартует в `resumed`, даже
/// если вкладку открыли в фоне, и отбрасывает событие, совпадающее с текущим
/// состоянием. Такая вкладка опрашивала бы сервер, а когда её покажут,
/// `visibilitychange` превратится в `resumed == resumed` и до приложения не
/// дойдёт. `document.visibilityState` честен с первого кадра.
AppForegroundSource createAppForegroundSource() {
  final pageVisibility = createPageVisibility();
  if (pageVisibility != null) {
    return PageVisibilityForegroundSource(pageVisibility);
  }
  return LifecycleAppForegroundSource();
}

/// Передний план по Page Visibility API (web): вкладка видима — опрашиваем,
/// даже если окно без фокуса.
class PageVisibilityForegroundSource implements AppForegroundSource {
  PageVisibilityForegroundSource(this._visibility)
    : _isForeground = _visibility.isVisible {
    _subscription = _visibility.changes.listen((_) => _sync());
  }

  final PageVisibility _visibility;
  final StreamController<bool> _changes = StreamController<bool>.broadcast();
  late final StreamSubscription<void> _subscription;
  bool _isForeground;

  @override
  bool get isForeground => _isForeground;

  @override
  Stream<bool> get changes => _changes.stream;

  void _sync() {
    final next = _visibility.isVisible;
    if (next == _isForeground) return;
    _isForeground = next;
    _changes.add(next);
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    _visibility.dispose();
    unawaited(_changes.close());
  }
}

/// Передний план по [AppLifecycleState] (native).
///
/// Передним планом считаются `resumed` и `inactive` (см.
/// [isForegroundLifecycleState]): `inactive` — приложение видно, но без
/// фокуса (шторка уведомлений, режим нескольких окон). Уход в фон проходит
/// через `hidden`.
class LifecycleAppForegroundSource
    with WidgetsBindingObserver
    implements AppForegroundSource {
  LifecycleAppForegroundSource()
    : _isForeground = isForegroundLifecycleState(
        WidgetsBinding.instance.lifecycleState,
      ) {
    WidgetsBinding.instance.addObserver(this);
  }

  final StreamController<bool> _changes = StreamController<bool>.broadcast();
  bool _isForeground;

  @override
  bool get isForeground => _isForeground;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final next = isForegroundLifecycleState(state);
    if (next == _isForeground) return;
    _isForeground = next;
    _changes.add(next);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_changes.close());
  }
}

/// Отображение жизненного цикла в «передний план».
///
/// `null` — движок ещё не сообщил состояние (самый старт приложения): экран
/// уже строится для пользователя, поэтому считаем его видимым.
bool isForegroundLifecycleState(AppLifecycleState? state) => switch (state) {
  null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
  AppLifecycleState.hidden ||
  AppLifecycleState.paused ||
  AppLifecycleState.detached => false,
};
