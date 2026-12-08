import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/push/push_launch_url.dart';

const _id = '3f2b8c4e-1a2b-4c3d-9e8f-0a1b2c3d4e5f';

void main() {
  group('parsePushNotificationId', () {
    test('UUID в любом регистре → нижний регистр', () {
      expect(parsePushNotificationId(_id.toUpperCase()), _id);
      expect(parsePushNotificationId(' $_id '), _id);
    });

    test('не UUID и не строка → null', () {
      for (final value in [null, 42, '', '../users/me', '${_id}x', 'n-1']) {
        expect(parsePushNotificationId(value), isNull, reason: '$value');
      }
    });
  });

  group('takePushLaunchParam', () {
    test('нет параметра — адрес не трогаем', () {
      expect(takePushLaunchParam(Uri.parse('https://app/shift?x=1')), isNull);
    });

    test('забирает id и оставляет путь без параметра', () {
      final param = takePushLaunchParam(
        Uri.parse('https://app/?push_notification_id=$_id'),
      );

      expect(param?.notificationId, _id);
      expect(param?.cleanUrl, '/');
    });

    test('остальные параметры и фрагмент сохраняются', () {
      final param = takePushLaunchParam(
        Uri.parse('https://app/shift?a=1&push_notification_id=$_id&b=2#top'),
      );

      expect(param?.notificationId, _id);
      expect(param?.cleanUrl, '/shift?a=1&b=2#top');
    });

    test('id не UUID (обход пути) — параметр стираем, перехода нет', () {
      for (final raw in ['..%2F..%2Fusers%2Fme', 'abc-1', '$_id/read']) {
        final param = takePushLaunchParam(
          Uri.parse('https://app/?push_notification_id=$raw'),
        );

        expect(param?.notificationId, isNull, reason: raw);
        expect(param?.cleanUrl, '/', reason: raw);
      }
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
