import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/theme/app_theme.dart';
import 'package:smenka_mobile/l10n/app_localizations.dart';
import 'package:smenka_mobile/pages/personal_shift_confirm/view/personal_shift_confirm_page.dart';

/// Модалка подтверждения персональной смены: в тупике после 409
/// `PERSONAL_SHIFT_NOT_CONFIRMED` без доступных организаций основное
/// действие про организацию не показывается (shift_personal_guard).
void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('ru'));
  });

  Widget harness(PersonalShiftConfirmPage page) => MaterialApp(
    theme: AppTheme.lightTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('ru'),
    home: Scaffold(body: page),
  );

  testWidgets('есть организации → «Выбрать организацию» и «Всё равно '
      'персональную»', (tester) async {
    await tester.pumpWidget(harness(const PersonalShiftConfirmPage()));

    expect(find.text(l10n.shiftPersonalConfirmChooseOrg), findsOneWidget);
    expect(find.text(l10n.shiftPersonalConfirmStartPersonal), findsOneWidget);
  });

  testWidgets('тупик без организаций → только «Всё равно персональную»', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(const PersonalShiftConfirmPage(offerOrganization: false)),
    );

    expect(find.text(l10n.shiftPersonalConfirmChooseOrg), findsNothing);
    expect(find.text(l10n.shiftPersonalConfirmStartPersonal), findsOneWidget);
  });
}
