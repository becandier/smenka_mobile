import 'dart:convert';

/// Access-токен в форме JWT для тестов авторизации.
///
/// Клиент подпись не проверяет и читает из payload только `sub`
/// (`lib/core/utils/jwt_subject.dart`), поэтому подпись здесь фиктивная.
/// [id] различает токены одного пользователя (как `exp`/`jti` у настоящих).
String testJwt(String subject, String id) {
  String encode(Map<String, Object> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final header = encode({'alg': 'HS256', 'typ': 'JWT'});
  final payload = encode({'sub': subject, 'jti': id});
  return '$header.$payload.signature';
}
