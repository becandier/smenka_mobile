import 'package:flutter/material.dart';
import 'package:smenka_mobile/app/main_app/view/app.dart';
import 'package:smenka_mobile/core/push/web_push_platform.dart';
import 'package:smenka_mobile/core/web/url_strategy.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureWebUrlStrategy();
  // До runApp: роутер не должен увидеть push_notification_id в адресе
  // (web_push, окно открыто нажатием на уведомление).
  captureWebPushLaunch();
  runApp(const App());
}
