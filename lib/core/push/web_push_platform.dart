/// Точка подключения платформенного слоя web push (`web_push`): в web-сборке —
/// Firebase Messaging и DOM, на Android/iOS и в тестах (Dart VM) — заглушка.
/// Импортировать нужно этот файл, а не конкретную реализацию.
library;

export 'web_push_platform_stub.dart'
    if (dart.library.js_interop) 'web_push_platform_web.dart';
