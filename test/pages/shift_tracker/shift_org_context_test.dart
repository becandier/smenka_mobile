import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/theme/app_theme.dart';
import 'package:smenka_mobile/data/domain/organization/models/_models.dart';
import 'package:smenka_mobile/l10n/app_localizations.dart';
import 'package:smenka_mobile/pages/shift_tracker/widgets/shift_org_context.dart';

Organization _org(String id, String name) => Organization(
  id: id,
  name: name,
  ownerId: 'owner1',
  inviteCode: 'INV$id',
  isDeleted: false,
  createdAt: DateTime.utc(2026),
  myRole: OrgMembershipRole.employee,
);

/// Плашка «Смена в: X» и селектор idle-экрана показывают только фактический
/// выбор кубита, а не «единственную доступную» организацию
/// (shift_personal_guard, A5): на проде сотрудник видел «АТЛЕТИКА», а
/// «Начать» уходила без `organization_id`.
void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('ru'));
  });

  Widget harness({
    required List<Organization> organizations,
    required Organization? selected,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360,
            child: ShiftOrgContext(
              organizations: organizations,
              selectedOrganization: selected,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
  }

  Size contextSize(WidgetTester tester) =>
      tester.getSize(find.byType(ShiftOrgContext));

  // Индикатор крутится бесконечно — pumpAndSettle не дождётся, хватает pump.
  group('одна доступная организация', () {
    final athletics = _org('org1', 'АТЛЕТИКА');

    testWidgets('выбрана она → плашка с её названием', (tester) async {
      await tester.pumpWidget(
        harness(organizations: [athletics], selected: athletics),
      );

      expect(find.text(l10n.shiftOrgBadge('АТЛЕТИКА')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('выбора нет → названия нет, индикатор, размер плашки тот же '
        '(вёрстка не прыгает)', (tester) async {
      await tester.pumpWidget(
        harness(organizations: [athletics], selected: athletics),
      );
      final badgeSize = contextSize(tester);

      await tester.pumpWidget(
        harness(organizations: [athletics], selected: null),
      );
      await tester.pump();

      expect(find.textContaining('АТЛЕТИКА'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(contextSize(tester), badgeSize);
    });
  });

  group('две и более доступных организации', () {
    final org1 = _org('org1', 'Org 1');
    final org2 = _org('org2', 'Org 2');

    DropdownButton<String> dropdown(WidgetTester tester) => tester
        .widget<DropdownButton<String>>(find.byType(DropdownButton<String>));

    testWidgets('селектор показывает фактический выбор', (tester) async {
      await tester.pumpWidget(
        harness(organizations: [org1, org2], selected: org2),
      );

      expect(dropdown(tester).value, 'org2');
      expect(dropdown(tester).onChanged, isNotNull);
    });

    testWidgets('выбора нет → поле без значения и заблокировано, высота та '
        'же', (tester) async {
      await tester.pumpWidget(
        harness(organizations: [org1, org2], selected: org2),
      );
      final selectorSize = contextSize(tester);

      await tester.pumpWidget(
        harness(organizations: [org1, org2], selected: null),
      );
      await tester.pump();

      expect(dropdown(tester).value, isNull);
      expect(dropdown(tester).onChanged, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(contextSize(tester), selectorSize);
    });
  });
}
