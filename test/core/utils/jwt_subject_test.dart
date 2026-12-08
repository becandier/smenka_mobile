import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/utils/jwt_subject.dart';

import '../../support/test_jwt.dart';

String _withPayload(String payload) =>
    'eyJhbGciOiJIUzI1NiJ9.'
    '${base64Url.encode(utf8.encode(payload)).replaceAll('=', '')}.sig';

void main() {
  group('jwtSubject', () {
    test('читает sub из payload без паддинга base64url', () {
      expect(jwtSubject(testJwt('user-1', 'a')), 'user-1');
      // Разная длина payload — разный хвост паддинга, который JWT опускает.
      expect(jwtSubject(testJwt('user-12', 'ab')), 'user-12');
      expect(jwtSubject(testJwt('user-123', 'abc')), 'user-123');
    });

    test('токены одного пользователя различаются, sub совпадает', () {
      final first = testJwt('user-1', 'a');
      final second = testJwt('user-1', 'b');

      expect(first, isNot(second));
      expect(jwtSubject(first), jwtSubject(second));
    });

    test('не JWT → null', () {
      expect(jwtSubject('A1'), isNull);
      expect(jwtSubject(''), isNull);
      expect(jwtSubject('a.b'), isNull);
      expect(jwtSubject('a.b.c.d'), isNull);
    });

    test('payload не base64url или не JSON → null', () {
      expect(jwtSubject('header.%%%.sig'), isNull);
      expect(jwtSubject(_withPayload('not json')), isNull);
    });

    test('нет sub, sub не строка или пустой → null', () {
      expect(jwtSubject(_withPayload('{"exp":1}')), isNull);
      expect(jwtSubject(_withPayload('{"sub":42}')), isNull);
      expect(jwtSubject(_withPayload('{"sub":""}')), isNull);
      expect(jwtSubject(_withPayload('["sub"]')), isNull);
    });
  });
}
