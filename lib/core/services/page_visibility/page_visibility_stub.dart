import 'package:smenka_mobile/core/services/page_visibility/page_visibility_api.dart';

/// Вне браузера Page Visibility API нет — передний план определяется по
/// `AppLifecycleState` (см. `createAppForegroundSource`).
PageVisibility? createPageVisibility() => null;
