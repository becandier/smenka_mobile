import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smenka_mobile/data/infrastructure/shift/_shift.dart';

class _MockDio extends Mock implements Dio {}

Map<String, dynamic> _shiftJson() => {
  'id': 'shift1',
  'user_id': 'u1',
  'started_at': '2026-12-08T15:53:24Z',
  'status': 'active',
  'pauses': <dynamic>[],
  'worked_seconds': 0,
};

/// Тело `POST /shifts/start`: флаг `personal_confirmed` уходит только при
/// явном подтверждении персональной смены (shift_personal_guard, B1).
void main() {
  late _MockDio dio;
  late ShiftDataSource dataSource;

  setUp(() {
    dio = _MockDio();
    dataSource = ShiftDataSource(dio: dio);
    when(
      () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
    ).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/shifts/start'),
        data: _shiftJson(),
      ),
    );
  });

  Object? sentBody() => verify(
    () => dio.post<Map<String, dynamic>>(
      '/shifts/start',
      data: captureAny(named: 'data'),
    ),
  ).captured.single;

  test('подтверждённая персональная смена → {"personal_confirmed": true} без '
      'organization_id', () async {
    await dataSource.startShift(personalConfirmed: true);

    expect(sentBody(), {'personal_confirmed': true});
  });

  test('обычный старт в организации — поля personal_confirmed нет', () async {
    await dataSource.startShift(organizationId: 'org1', workLocationId: 'wl1');

    expect(sentBody(), {'organization_id': 'org1', 'work_location_id': 'wl1'});
  });

  test(
    'старт по фото (geo_fallback_start) — поля personal_confirmed нет',
    () async {
      await dataSource.startShift(
        organizationId: 'org1',
        workLocationId: 'wl1',
        geoFallbackPhotoId: 'f1',
        geoFallbackReason: 'permission_denied',
      );

      expect(
        sentBody(),
        isA<Map<String, dynamic>>().having(
          (body) => body.containsKey('personal_confirmed'),
          'содержит personal_confirmed',
          isFalse,
        ),
      );
    },
  );

  test('персональный старт пользователя без организаций — тело пустое, как '
      'и раньше', () async {
    await dataSource.startShift();

    expect(sentBody(), isNull);
  });
}
