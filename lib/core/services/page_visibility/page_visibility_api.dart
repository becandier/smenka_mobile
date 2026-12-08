/// Page Visibility API браузера (`document.visibilityState` и событие
/// `visibilitychange`) — источник «переднего плана» на web
/// (`checklist_notifications`).
///
/// Реализаций две, подключаются conditional export'ом
/// (`page_visibility.dart`): web — DOM через `package:web`, native и
/// `flutter test` (VM) — заглушка без DOM, там видимость берётся из
/// `AppLifecycleState`.
abstract interface class PageVisibility {
  /// `document.visibilityState == 'visible'`.
  bool get isVisible;

  /// Срабатывает на каждое `visibilitychange`; актуальное значение —
  /// [isVisible].
  Stream<void> get changes;

  /// Снимает DOM-слушатель и закрывает [changes].
  void dispose();
}
