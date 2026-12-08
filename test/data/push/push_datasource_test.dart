import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/push/_push.dart';
import 'package:smenka_mobile/data/infrastructure/auth/datasource/auth_datasource.dart';
import 'package:smenka_mobile/data/infrastructure/notification/datasource/notification_datasource.dart';
import 'package:smenka_mobile/data/infrastructure/push/_push.dart';

/// Записывает запросы и отвечает телом без конверта `{data}`: его снимает
/// `ApiResponseInterceptor`, которого здесь нет.
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.body);

  final Object? body;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_RecordingAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;

void main() {
  group('PushDataSource', () {
    test('GET /push/config → PushConfig с ключом', () async {
      final adapter = _RecordingAdapter({
        'enabled': true,
        'web_vapid_key': 'key-1',
      });
      final repository = PushRepositoryImpl(
        dataSource: PushDataSource(dio: _dio(adapter)),
      );

      final config = (await repository.getConfig()).dataOrNull;

      expect(adapter.requests.single.path, '/push/config');
      expect(config?.vapidKey, 'key-1');
    });

    test(
      'POST /push/devices: app=mobile, platform=web, user_agent ≤ 512',
      () async {
        final adapter = _RecordingAdapter({
          'id': 'device-1',
          'app': 'mobile',
          'platform': 'web',
          'created_at': '2026-12-08T10:00:00Z',
        });
        final repository = PushRepositoryImpl(
          dataSource: PushDataSource(dio: _dio(adapter)),
        );

        final device = (await repository.registerDevice(
          token: 'fcm-token',
          platform: PushDevicePlatform.web,
          userAgent: 'u' * 600,
        )).dataOrNull;

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/push/devices');
        final body = request.data as Map<String, dynamic>;
        expect(body['token'], 'fcm-token');
        expect(body['app'], 'mobile');
        expect(body['platform'], 'web');
        expect((body['user_agent'] as String).length, 512);
        expect(device?.id, 'device-1');
        expect(device?.createdAt, DateTime.utc(2026, 12, 8, 10));
        // Под блокировкой push: запрос целиком не дольше 20 с.
        expect(request.connectTimeout, const Duration(seconds: 10));
        expect(request.receiveTimeout, const Duration(seconds: 10));
      },
    );

    test('пустой user_agent не отправляется', () async {
      final adapter = _RecordingAdapter({
        'id': 'device-1',
        'created_at': '2026-12-08T10:00:00Z',
      });

      await PushDataSource(
        dio: _dio(adapter),
      ).registerDevice(token: 't', platform: 'web', userAgent: '');

      final body = adapter.requests.single.data as Map<String, dynamic>;
      expect(body.containsKey('user_agent'), isFalse);
    });

    test('DELETE /push/devices/{id}', () async {
      final adapter = _RecordingAdapter(null);

      await PushDataSource(dio: _dio(adapter)).deleteDevice('device-1');

      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(request.path, '/push/devices/device-1');
      expect(request.connectTimeout, const Duration(seconds: 10));
      expect(request.receiveTimeout, const Duration(seconds: 10));
    });
  });

  group('PushConfig.vapidKey', () {
    test('выключен или без ключа → null', () {
      expect(const PushConfig(enabled: false, webVapidKey: 'k').vapidKey, null);
      expect(const PushConfig(enabled: true).vapidKey, isNull);
      expect(const PushConfig(enabled: true, webVapidKey: '').vapidKey, null);
    });
  });

  group('AuthDataSource.logout', () {
    test('с устройством → push_token в теле', () async {
      final adapter = _RecordingAdapter(null);

      await AuthDataSource(
        dio: _dio(adapter),
      ).logout(refreshToken: 'r1', pushToken: 'fcm-token');

      expect(adapter.requests.single.path, '/auth/logout');
      expect(adapter.requests.single.data, {
        'refresh_token': 'r1',
        'push_token': 'fcm-token',
      });
    });

    test('без устройства → тело как раньше', () async {
      final adapter = _RecordingAdapter(null);

      await AuthDataSource(dio: _dio(adapter)).logout(refreshToken: 'r1');

      expect(adapter.requests.single.data, {'refresh_token': 'r1'});
    });
  });

  test('GET /notifications/{id}: id кодируется как один сегмент', () async {
    final adapter = _RecordingAdapter({
      'id': 'n-1',
      'type': 'checklist_reminder',
      'title': 'Заполните чек-лист',
      'is_read': false,
      'created_at': '2026-12-08T10:00:00Z',
    });

    await NotificationDataSource(
      dio: _dio(adapter),
    ).getNotification('../users/me');

    expect(adapter.requests.single.path, '/notifications/..%2Fusers%2Fme');
  });

  test('GET /notifications/{id}', () async {
    final adapter = _RecordingAdapter({
      'id': 'n-1',
      'type': 'checklist_reminder',
      'title': 'Заполните чек-лист',
      'is_read': false,
      'created_at': '2026-12-08T10:00:00Z',
    });

    final dto = await NotificationDataSource(
      dio: _dio(adapter),
    ).getNotification('n-1');

    expect(adapter.requests.single.path, '/notifications/n-1');
    expect(dto.id, 'n-1');
    expect(dto.isRead, isFalse);
  });
}
