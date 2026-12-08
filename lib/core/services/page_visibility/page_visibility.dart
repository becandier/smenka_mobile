/// Точка подключения Page Visibility API: в web-сборке — DOM, на Android/iOS
/// и в тестах (Dart VM) — заглушка, возвращающая `null`. Импортировать нужно
/// именно этот файл, а не конкретную реализацию.
library;

export 'page_visibility_api.dart';
export 'page_visibility_stub.dart'
    if (dart.library.js_interop) 'page_visibility_web.dart';
