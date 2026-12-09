import 'package:smenka_mobile/data/domain/push/models/_models.dart';
import 'package:smenka_mobile/data/infrastructure/push/datasource/dto/_dto.dart';

extension PushConfigMapper on PushConfigDto {
  PushConfig toDomain() =>
      PushConfig(enabled: enabled, webVapidKey: webVapidKey);
}

extension PushDeviceMapper on PushDeviceDto {
  PushDevice toDomain() => PushDevice(id: id, createdAt: createdAt);
}
