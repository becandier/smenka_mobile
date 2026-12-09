import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/push/web_push_platform_api.dart';
import 'package:smenka_mobile/core/theme/app_theme.dart';
import 'package:smenka_mobile/data/api/local/push_device_storage.dart';
import 'package:smenka_mobile/data/domain/auth/_auth.dart';
import 'package:smenka_mobile/data/domain/push/_push.dart';
import 'package:smenka_mobile/l10n/app_localizations.dart';
import 'package:smenka_mobile/shared/push/_push.dart';
import 'package:smenka_mobile/widgets/push_permission_banner.dart';

import '../../support/fake_app_foreground.dart';
import '../../support/fake_web_push_platform.dart';

class _MockPushRepository extends Mock implements PushRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late AppLocalizations l10n;
  late _MockPushRepository repository;
  late FakeWebPushPlatform platform;
  late PushDeviceStorage storage;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('ru'));
    registerFallbackValue(PushDevicePlatform.web);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = PushDeviceStorage(prefs: await SharedPreferences.getInstance());
    repository = _MockPushRepository();
    platform = FakeWebPushPlatform(permission: WebPushPermission.notDetermined);
    when(() => repository.getConfig()).thenAnswer(
      (_) async =>
          const Task.success(PushConfig(enabled: true, webVapidKey: 'k')),
    );
    when(
      () => repository.registerDevice(
        token: any(named: 'token'),
        platform: any(named: 'platform'),
        userAgent: any(named: 'userAgent'),
      ),
    ).thenAnswer(
      (_) async => Task.success(
        PushDevice(id: 'device-1', createdAt: DateTime.utc(2026, 12)),
      ),
    );
  });

  Future<PushCubit> pump(
    WidgetTester tester, {
    VoidCallback? onShowInstallGuide,
  }) async {
    final authRepository = _MockAuthRepository();
    when(() => authRepository.authNotifier).thenReturn(
      AuthStateNotifier()..setState(const AuthState.authenticated()),
    );
    when(() => authRepository.currentUserId).thenReturn('user-a');
    when(
      () => authRepository.sessionEnded,
    ).thenAnswer((_) => const Stream<String?>.empty());
    when(authRepository.confirmSession).thenAnswer((_) async => true);
    final cubit = PushCubit(
      repository: repository,
      storage: storage,
      authRepository: authRepository,
      platform: platform,
      foreground: FakeAppForeground(),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ru'),
        home: BlocProvider<PushCubit>.value(
          value: cubit,
          child: Scaffold(
            body: PushPermissionBanner(
              onShowInstallGuide: onShowInstallGuide ?? () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('«Включить» запрашивает разрешение, плашка исчезает', (
    tester,
  ) async {
    final cubit = await pump(tester);
    expect(find.text(l10n.pushBannerEnableText), findsOneWidget);

    await tester.tap(find.text(l10n.pushBannerEnableAction));
    await tester.pumpAndSettle();

    expect(platform.requestPermissionCalls, 1);
    expect(cubit.state.isRegistered, isTrue);
    expect(find.text(l10n.pushBannerEnableText), findsNothing);
  });

  testWidgets('пока идёт включение → индикатор вместо «Включить», кнопка '
      'неактивна', (tester) async {
    final gate = platform.permissionGate = Completer<void>();
    await pump(tester);

    await tester.tap(find.text(l10n.pushBannerEnableAction));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(l10n.pushBannerEnableAction), findsNothing);
    final action = tester.widget<TextButton>(
      find.ancestor(
        of: find.byType(CircularProgressIndicator),
        matching: find.byType(TextButton),
      ),
    );
    expect(action.onPressed, isNull);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(l10n.pushBannerEnableText), findsNothing);
  });

  testWidgets('«Не сейчас» скрывает плашку', (tester) async {
    await pump(tester);

    await tester.tap(find.text(l10n.pushBannerLater));
    await tester.pumpAndSettle();

    expect(find.text(l10n.pushBannerEnableText), findsNothing);
    expect(storage.bannerSnoozedUntil, isNotNull);
    expect(platform.requestPermissionCalls, 0);
  });

  testWidgets('iPhone в Safari → подсказка установки ведёт к инструкции', (
    tester,
  ) async {
    platform
      ..isIos = true
      ..supported = false
      ..permission = WebPushPermission.unsupported;
    var guideOpened = 0;
    await pump(tester, onShowInstallGuide: () => guideOpened++);

    expect(find.text(l10n.pushBannerInstallText), findsOneWidget);
    expect(find.text(l10n.pushBannerEnableText), findsNothing);

    await tester.tap(find.text(l10n.pushBannerInstallAction));
    await tester.pump();

    expect(guideOpened, 1);
    expect(platform.requestPermissionCalls, 0);
  });

  testWidgets('разрешение уже есть → пусто', (tester) async {
    platform.permission = WebPushPermission.granted;
    await pump(tester);

    expect(find.text(l10n.pushBannerEnableText), findsNothing);
    expect(find.text(l10n.pushBannerInstallText), findsNothing);
  });
}
