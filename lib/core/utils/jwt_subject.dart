import 'dart:convert';

/// `sub` из payload JWT — id пользователя сессии (`smenka_back`,
/// `core/security.py`).
///
/// Подпись не проверяется: значение нужно клиенту только чтобы отличить
/// пару токенов другого пользователя (несколько вкладок web), доверие к
/// токену остаётся за сервером. `null`, если строка не JWT или в payload нет
/// непустого строкового `sub`.
String? jwtSubject(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return null;
  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    return switch (payload) {
      {'sub': final String subject} when subject.isNotEmpty => subject,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}
