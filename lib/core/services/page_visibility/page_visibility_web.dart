import 'dart:async';
import 'dart:js_interop';

import 'package:smenka_mobile/core/services/page_visibility/page_visibility_api.dart';
import 'package:web/web.dart' as web;

/// Page Visibility API документа. Файл подключается только в web-сборке
/// (conditional export в `page_visibility.dart`).
PageVisibility? createPageVisibility() => _DocumentPageVisibility();

class _DocumentPageVisibility implements PageVisibility {
  _DocumentPageVisibility() {
    web.document.addEventListener('visibilitychange', _listener);
  }

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Тот же JS-объект функции нужен и для `removeEventListener`.
  late final web.EventListener _listener = ((web.Event _) {
    _changes.add(null);
  }).toJS;

  @override
  bool get isVisible => web.document.visibilityState == 'visible';

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void dispose() {
    web.document.removeEventListener('visibilitychange', _listener);
    unawaited(_changes.close());
  }
}
