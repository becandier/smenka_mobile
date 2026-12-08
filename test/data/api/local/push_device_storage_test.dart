import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';

void main() {
  late PushDeviceStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = PushDeviceStorage(prefs: await SharedPreferences.getInstance());
  });

  test('флаг «выключено» хранится по пользователю', () async {
    await storage.setDisabledFor('user-a', disabled: true);

    expect(storage.isDisabledFor('user-a'), isTrue);
    expect(storage.isDisabledFor('user-b'), isFalse);
    expect(storage.isDisabledFor(null), isFalse);

    await storage.setDisabledFor('user-b', disabled: true);
    await storage.setDisabledFor('user-a', disabled: false);
    expect(storage.isDisabledFor('user-a'), isFalse);
    expect(storage.isDisabledFor('user-b'), isTrue);
  });

  test('очистка устройства не сбрасывает флаги пользователей', () async {
    await storage.saveDevice(id: 'device-1', token: 'fcm', userId: 'user-a');
    await storage.setDisabledFor('user-a', disabled: true);

    await storage.clearDevice();

    expect(storage.deviceId, isNull);
    expect(storage.token, isNull);
    expect(storage.deviceUserId, isNull);
    expect(storage.isDisabledFor('user-a'), isTrue);
  });

  test('пометка «нужна отписка» снимается записью и очисткой '
      'устройства', () async {
    await storage.saveDevice(id: 'device-1', token: 'fcm', userId: 'user-a');
    await storage.markRevokePending();
    expect(storage.isRevokePending, isTrue);

    await storage.saveDevice(id: 'device-2', token: 'fcm-2', userId: 'user-b');
    expect(storage.isRevokePending, isFalse);

    await storage.markRevokePending();
    await storage.clearDevice();
    expect(storage.isRevokePending, isFalse);
    expect(storage.hasDevice, isFalse);
  });

  test('без userId флаг не сохраняется', () async {
    await storage.setDisabledFor(null, disabled: true);

    expect(storage.isDisabledFor(null), isFalse);
  });

  test('повреждённое значение — флагов нет', () async {
    SharedPreferences.setMockInitialValues({'push_disabled_users': 'not-json'});
    storage = PushDeviceStorage(prefs: await SharedPreferences.getInstance());
    await storage.reload();

    expect(storage.isDisabledFor('user-a'), isFalse);
    await storage.setDisabledFor('user-a', disabled: true);
    expect(storage.isDisabledFor('user-a'), isTrue);
  });
}
