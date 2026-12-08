/// Разбор адреса, с которым service worker открывает окно по нажатию на
/// push (`web/firebase-messaging-sw.js`: `/?push_notification_id=<id>`).
///
/// Чистая логика без DOM — покрыта тестами на VM; web-реализация только
/// применяет результат к `history`.
library;

/// Параметр адреса с id уведомления. Тот же литерал в SW.
const pushLaunchQueryParam = 'push_notification_id';

/// Результат [takePushLaunchParam].
typedef PushLaunchParam = ({String? notificationId, String cleanUrl});

/// Забирает из [uri] id уведомления и возвращает адрес без этого параметра
/// (путь, остальные параметры и фрагмент сохраняются). `null`, если
/// параметра нет: адрес трогать не нужно.
PushLaunchParam? takePushLaunchParam(Uri uri) {
  final params = Map<String, List<String>>.of(uri.queryParametersAll);
  final values = params.remove(pushLaunchQueryParam);
  if (values == null) return null;

  final id = values.map((v) => v.trim()).where((v) => v.isNotEmpty).firstOrNull;
  final query = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
  final fragment = uri.hasFragment ? '#${uri.fragment}' : '';
  final path = uri.path.isEmpty ? '/' : uri.path;
  return (notificationId: id, cleanUrl: '$path$query$fragment');
}
