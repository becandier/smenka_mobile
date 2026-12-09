/// Адрес, с которым service worker открывает окно по нажатию на push
/// (`web/firebase-messaging-sw.js`: `/?push_notification_id=<id>`).
///
/// Разбор — чистая логика, покрыта тестами на VM; адрес переписывает
/// `replaceBrowserPath` (на native — no-op).
library;

import 'package:smenka_mobile/core/web/url_strategy.dart';

/// Параметр адреса с id уведомления. Тот же литерал в SW.
const pushLaunchQueryParam = 'push_notification_id';

/// Результат [takePushLaunchParam].
typedef PushLaunchParam = ({String? notificationId, String cleanUrl});

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// id уведомления из push (адрес запуска, сообщение SW) — UUID
/// `notifications.id`; иначе `null`. Адрес и `postMessage` приходят извне:
/// без проверки `..%2F` в id превратил бы `GET /notifications/{id}` в
/// авторизованный запрос на произвольный путь API.
String? parsePushNotificationId(Object? value) {
  if (value is! String) return null;
  final id = value.trim();
  return _uuid.hasMatch(id) ? id.toLowerCase() : null;
}

/// Забирает из [uri] id уведомления и возвращает адрес без этого параметра
/// (путь, остальные параметры и фрагмент сохраняются). `null`, если
/// параметра нет: адрес трогать не нужно. id не UUID — параметр стирается,
/// перехода нет.
PushLaunchParam? takePushLaunchParam(Uri uri) {
  final params = Map<String, List<String>>.of(uri.queryParametersAll);
  final values = params.remove(pushLaunchQueryParam);
  if (values == null) return null;

  final id = values.map(parsePushNotificationId).nonNulls.firstOrNull;
  final query = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
  final fragment = uri.hasFragment ? '#${uri.fragment}' : '';
  final path = uri.path.isEmpty ? '/' : uri.path;
  return (notificationId: id, cleanUrl: '$path$query$fragment');
}

String? _launchNotificationId;

/// Вызывается из `main()` после `configureWebUrlStrategy()` и до `runApp`:
/// забирает `push_notification_id` из адреса и стирает его, пока роутер не
/// прочитал стартовый путь. Иначе F5 повторил бы переход, а параметр остался
/// бы в адресе текущего экрана. Путь берётся из адреса как есть — верно при
/// `--base-href=/` (так собирает `Dockerfile`).
void captureWebPushLaunch() {
  final param = takePushLaunchParam(Uri.base);
  if (param == null) return;
  _launchNotificationId = param.notificationId;
  replaceBrowserPath(param.cleanUrl);
}

/// id уведомления, с которым открыто окно; забирается один раз.
String? takeWebPushLaunchNotificationId() {
  final id = _launchNotificationId;
  _launchNotificationId = null;
  return id;
}
