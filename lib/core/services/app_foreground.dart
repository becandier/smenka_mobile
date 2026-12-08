import 'dart:async';

import 'package:flutter/widgets.dart';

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

/// Передний план по [AppLifecycleState] — одна реализация на web и native.
///
/// На web движок Flutter сам транслирует Page Visibility API в жизненный
/// цикл: `visibilitychange` → `hidden`/`resumed`, а `blur`/`focus` окна →
/// `inactive`/`resumed` (`_BrowserAppLifecycleState` в web-движке). Поэтому
/// отдельный JS-interop не нужен.
///
/// Передним планом считаются `resumed` и `inactive` (см.
/// [isForegroundLifecycleState]): `inactive` — приложение видно, но без
/// фокуса (окно браузера рядом с другим, шторка уведомлений). Уход в фон на
/// всех платформах проходит через `hidden`.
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
