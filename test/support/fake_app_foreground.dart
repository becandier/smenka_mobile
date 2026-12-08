import 'dart:async';

import 'package:smenka_mobile/core/services/app_foreground.dart';

/// Управляемый «передний план» вместо `WidgetsBinding`/Page Visibility.
/// Как и настоящий источник, повторы не шлёт.
class FakeAppForeground implements AppForegroundSource {
  FakeAppForeground({bool isForeground = true}) : _isForeground = isForeground;

  final StreamController<bool> _changes = StreamController<bool>.broadcast();
  bool _isForeground;
  bool disposed = false;

  @override
  bool get isForeground => _isForeground;

  @override
  Stream<bool> get changes => _changes.stream;

  void setForeground({required bool value}) {
    if (value == _isForeground) return;
    _isForeground = value;
    _changes.add(value);
  }

  @override
  void dispose() {
    disposed = true;
    unawaited(_changes.close());
  }
}
