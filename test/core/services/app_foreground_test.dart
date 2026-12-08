import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/services/app_foreground.dart';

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
}
