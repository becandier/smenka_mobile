import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/push/push_launch_url.dart';

void main() {
  group('takePushLaunchParam', () {
    test('нет параметра — адрес не трогаем', () {
      expect(takePushLaunchParam(Uri.parse('https://app/shift?x=1')), isNull);
    });

    test('забирает id и оставляет путь без параметра', () {
      final param = takePushLaunchParam(
        Uri.parse('https://app/?push_notification_id=abc-1'),
      );

      expect(param?.notificationId, 'abc-1');
      expect(param?.cleanUrl, '/');
    });

    test('остальные параметры и фрагмент сохраняются', () {
      final param = takePushLaunchParam(
        Uri.parse('https://app/shift?a=1&push_notification_id=n&b=2#top'),
      );

      expect(param?.notificationId, 'n');
      expect(param?.cleanUrl, '/shift?a=1&b=2#top');
    });

    test('пустое значение — параметр стираем, перехода нет', () {
      final param = takePushLaunchParam(
        Uri.parse('https://app/?push_notification_id='),
      );

      expect(param?.notificationId, isNull);
      expect(param?.cleanUrl, '/');
    });
  });
}
