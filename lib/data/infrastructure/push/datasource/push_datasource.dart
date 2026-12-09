import 'package:dio/dio.dart';
import 'package:smenka_mobile/data/infrastructure/push/datasource/dto/_dto.dart';

/// `/push/*` (фича `web_push`).
class PushDataSource {
  PushDataSource({required Dio dio}) : _dio = dio;

  final Dio _dio;

  /// Это приложение в контракте `POST /push/devices` (`admin` — веб-админка).
  static const _app = 'mobile';

  /// Сервер хранит `user_agent` в `varchar(512)` и обрезает сам; режем и
  /// здесь, чтобы длинная строка не упёрлась в валидацию.
  static const _userAgentMaxLength = 512;

  /// `POST` и `DELETE` устройства идут под блокировкой push, общей для всех
  /// вкладок (`PushCubit`), а у основного Dio таймаутов нет: зависший запрос
  /// держал бы её. Web-адаптер ставит `xhr.timeout = connectTimeout +
  /// receiveTimeout` — запрос целиком не дольше 20 с; таймаут приходит как
  /// `NETWORK_ERROR`. `sendTimeout` на web без тела запроса не применяется.
  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 10);

  Options get _deviceRequestOptions =>
      Options(connectTimeout: connectTimeout, receiveTimeout: receiveTimeout);

  Future<PushConfigDto> getConfig() async {
    final response = await _dio.get<Map<String, dynamic>>('/push/config');
    return PushConfigDto.fromJson(_requireData(response.data));
  }

  Future<PushDeviceDto> registerDevice({
    required String token,
    required String platform,
    String? userAgent,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/push/devices',
      data: {
        'token': token,
        'app': _app,
        'platform': platform,
        if (userAgent != null && userAgent.isNotEmpty)
          'user_agent': userAgent.length > _userAgentMaxLength
              ? userAgent.substring(0, _userAgentMaxLength)
              : userAgent,
      },
      options: _deviceRequestOptions,
    );
    return PushDeviceDto.fromJson(_requireData(response.data));
  }

  Future<void> deleteDevice(String deviceId) async {
    await _dio.delete<void>(
      '/push/devices/$deviceId',
      options: _deviceRequestOptions,
    );
  }

  Map<String, dynamic> _requireData(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Пустой ответ /push');
    }
    return data;
  }
}
