import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/services/app_foreground.dart';
import 'package:smenka_mobile/core/services/page_visibility/page_visibility.dart';

/// Управляемый `document.visibilityState` + `visibilitychange`.
class _FakePageVisibility implements PageVisibility {
  _FakePageVisibility({required this.isVisible});

  @override
  bool isVisible;

  final StreamController<void> _changes = StreamController<void>.broadcast();
  bool disposed = false;

  /// Браузер сменил видимость и прислал `visibilitychange`.
  void fire({required bool visible}) {
    isVisible = visible;
    _changes.add(null);
  }

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void dispose() {
    disposed = true;
    unawaited(_changes.close());
  }
}

/// Передний план для опроса счётчика уведомлений (`checklist_notifications`).
/// На web движок Flutter сам переводит Page Visibility в жизненный цикл:
/// вкладка скрыта → `hidden`, показана → `resumed`, окно без фокуса →
/// `inactive`.
void main() {
  test('видимые состояния — передний план, скрытые — фон', () {
    expect(isForegroundLifecycleState(null), isTrue);
    expect(isForegroundLifecycleState(AppLifecycleState.resumed), isTrue);
    expect(isForegroundLifecycleState(AppLifecycleState.inactive), isTrue);
    expect(isForegroundLifecycleState(AppLifecycleState.hidden), isFalse);
    expect(isForegroundLifecycleState(AppLifecycleState.paused), isFalse);
    expect(isForegroundLifecycleState(AppLifecycleState.detached), isFalse);
  });

  testWidgets('шлёт только реальные смены переднего плана', (tester) async {
    final binding = tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final source = LifecycleAppForegroundSource();
    final events = <bool>[];
    final subscription = source.changes.listen(events.add);
    addTearDown(() async {
      await subscription.cancel();
      source.dispose();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    expect(source.isForeground, isTrue);

    // Уход в фон: resumed → inactive → hidden → paused.
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(source.isForeground, isFalse);
    expect(events, [false]);

    // Возврат: paused → hidden → inactive → resumed.
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(source.isForeground, isTrue);
    expect(events, [false, true]);
  });

  // Ревью №6: вкладку открыли в фоне. Движок стартует в `resumed`, а
  // `document.visibilityState` — честное `hidden`.
  group('Page Visibility (web)', () {
    test('вкладка открыта в фоне — не передний план с первого кадра', () {
      final source = PageVisibilityForegroundSource(
        _FakePageVisibility(isVisible: false),
      );
      addTearDown(source.dispose);

      expect(source.isForeground, isFalse);
    });

    test('visibilitychange: шлёт только реальные смены', () async {
      final visibility = _FakePageVisibility(isVisible: false);
      final source = PageVisibilityForegroundSource(visibility);
      final events = <bool>[];
      final subscription = source.changes.listen(events.add);
      addTearDown(subscription.cancel);

      visibility.fire(visible: true);
      await pumpEventQueue();
      visibility.fire(visible: true);
      await pumpEventQueue();
      visibility.fire(visible: false);
      await pumpEventQueue();

      expect(events, [true, false]);
      expect(source.isForeground, isFalse);

      source.dispose();
      expect(visibility.disposed, isTrue);
    });
  });
}
