import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/network/task_handler.dart';
import 'package:smenka_mobile/data/domain/push/_push.dart';
import 'package:smenka_mobile/data/infrastructure/push/datasource/push_datasource.dart';
import 'package:smenka_mobile/data/infrastructure/push/mappers/_mappers.dart';

class PushRepositoryImpl with TaskHandler implements PushRepository {
  PushRepositoryImpl({required PushDataSource dataSource})
    : _dataSource = dataSource;

  final PushDataSource _dataSource;

  @override
  Future<Task<PushConfig>> getConfig() {
    return execute(() async => (await _dataSource.getConfig()).toDomain());
  }

  @override
  Future<Task<PushDevice>> registerDevice({
    required String token,
    required PushDevicePlatform platform,
    String? userAgent,
  }) {
    return execute(() async {
      final dto = await _dataSource.registerDevice(
        token: token,
        platform: platform.value,
        userAgent: userAgent,
      );
      return dto.toDomain();
    });
  }

  @override
  Future<Task<void>> deleteDevice(String deviceId) {
    return executeVoid(() => _dataSource.deleteDevice(deviceId));
  }
}
