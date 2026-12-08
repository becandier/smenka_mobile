import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/firebase_options.dart';

/// Сверка `web/firebase-messaging-sw.js` с приложением (web_push).
///
/// Сам SW — JavaScript и Flutter-тестами не исполняется, но две вещи в нём
/// должны совпадать с Dart-частью, и рассинхрон молча ломает push:
/// - версия Firebase JS SDK — с той, что грузит страница (firebase_core_web):
///   страница и SW делят IndexedDB с токеном;
/// - web-конфиг Firebase — с `DefaultFirebaseOptions.web`.
void main() {
  final sw = File('web/firebase-messaging-sw.js').readAsStringSync();

  test('версия Firebase JS SDK совпадает с firebase_core_web', () {
    final swVersion = RegExp(
      "const FIREBASE_JS_SDK_VERSION = '([^']+)';",
    ).firstMatch(sw)?.group(1);
    expect(swVersion, isNotNull, reason: 'в SW не найдена версия SDK');

    final source = File.fromUri(
      _packageRoot(
        'firebase_core_web',
      ).resolve('lib/src/firebase_sdk_version.dart'),
    ).readAsStringSync();
    final pageVersion = RegExp(
      "supportedFirebaseJsSdkVersion = '([^']+)';",
    ).firstMatch(source)?.group(1);

    expect(swVersion, pageVersion);
  });

  test('web-конфиг Firebase совпадает с DefaultFirebaseOptions.web', () {
    const options = DefaultFirebaseOptions.web;
    for (final entry in {
      'apiKey': options.apiKey,
      'appId': options.appId,
      'messagingSenderId': options.messagingSenderId,
      'projectId': options.projectId,
    }.entries) {
      expect(
        sw,
        contains("${entry.key}: '${entry.value}'"),
        reason: '${entry.key} в SW отличается от firebase_options.dart',
      );
    }
  });

  test('обработчики SW зарегистрированы до загрузки Firebase SDK', () {
    final click = sw.indexOf("addEventListener('notificationclick'");
    final push = sw.indexOf("addEventListener('push'");
    final sdk = sw.indexOf('importScripts(');
    expect(click, isNonNegative);
    expect(push, isNonNegative);
    expect(click < sdk && push < sdk, isTrue);
  });
}

/// Корень пакета из `.dart_tool/package_config.json`: `flutter test` не
/// поддерживает `Isolate.resolvePackageUri`.
Uri _packageRoot(String name) {
  final configFile = File('.dart_tool/package_config.json');
  final config =
      jsonDecode(configFile.readAsStringSync()) as Map<String, dynamic>;
  final packages = (config['packages'] as List<dynamic>)
      .cast<Map<String, dynamic>>();
  final package = packages.firstWhere((p) => p['name'] == name);
  final root = package['rootUri'] as String;
  final base = configFile.absolute.uri;
  final resolved = base.resolve(root);
  return resolved.path.endsWith('/') ? resolved : Uri.parse('$resolved/');
}
