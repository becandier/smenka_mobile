import 'package:flutter/material.dart';
import 'package:smenka_mobile/core/theme/colors/app_colors.dart.dart';
import 'package:smenka_mobile/data/domain/organization/models/_models.dart';
import 'package:smenka_mobile/l10n/localization_extension.dart';

/// Контекст старта на idle-экране: плашка «Смена в: <Название>» при одной
/// доступной организации, селектор при двух и более.
///
/// Показывает только фактический выбор кубита ([selectedOrganization]), а не
/// «единственную доступную» организацию (shift_personal_guard, A5). Раньше
/// плашка рисовалась по количеству организаций: сотрудник видел название, а
/// «Начать» уходила без `organization_id` и стартовала персональную смену.
/// Пока выбора нет (предвыбор ещё не применён), на месте названия —
/// индикатор в блоке того же размера: вёрстка не прыгает, а экран не
/// утверждает, что смена начнётся в организации.
///
/// [organizations] — доступные для смены организации
/// (`ShiftTrackerState.availableOrganizations`), непустой список.
///
/// Отдельная библиотека, а не `part` страницы: страница тянет роутер с
/// web-only зависимостями, и widget-тест под VM её не скомпилирует.
class ShiftOrgContext extends StatelessWidget {
  const ShiftOrgContext({
    required this.organizations,
    required this.selectedOrganization,
    required this.onChanged,
    super.key,
  });

  final List<Organization> organizations;
  final Organization? selectedOrganization;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    if (organizations.length > 1) {
      return _OrgSelector(
        organizations: organizations,
        selectedOrganizationId: selectedOrganization?.id,
        onChanged: onChanged,
      );
    }
    return _SingleOrgBadge(organizationName: selectedOrganization?.name);
  }
}

/// Неинтерактивная плашка «Смена в: <Название>» — заменяет селектор, когда
/// доступна ровно одна организация: выбирать не из чего, а раньше в этом
/// случае селектор либо не показывался вовсе, либо равноправно предлагал
/// персональную (тот самый баг, который чинит shift_org_default).
///
/// [organizationName] `null` — выбора ещё нет: тот же блок с индикатором
/// вместо иконки и без текста, высота строки сохраняется.
class _SingleOrgBadge extends StatelessWidget {
  const _SingleOrgBadge({required this.organizationName});

  final String? organizationName;

  static const double _iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final name = organizationName;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            if (name == null)
              const SizedBox.square(
                dimension: _iconSize,
                child: CircularProgressIndicator.adaptive(strokeWidth: 2),
              )
            else
              Icon(
                Icons.apartment_outlined,
                size: _iconSize,
                color: colors.primary,
              ),
            const SizedBox(width: 8),
            Expanded(
              // Пустая строка того же стиля держит высоту строки текста.
              child: Text(
                name == null ? '' : context.l10n.shiftOrgBadge(name),
                style: labelStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Селектор выбирает только между организациями, доступными для смены
/// (`myRole != owner`) — персональная смена в него не входит, это отдельная
/// второстепенная ссылка на idle-экране (см. `_PersonalShiftLink`,
/// `shift_org_default/mobile.md`, блок A). Значение — одна из
/// [organizations]. `null` бывает только кратковременно, пока предвыбор не
/// применён (shift_personal_guard, A5): поле тогда заблокировано и вместо
/// названия показывает индикатор, высота та же.
class _OrgSelector extends StatelessWidget {
  const _OrgSelector({
    required this.organizations,
    required this.selectedOrganizationId,
    required this.onChanged,
  });

  final List<Organization> organizations;
  final String? selectedOrganizationId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.shiftSelectOrg, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          // initialValue применяется один раз при создании state формы:
          // ValueKey пересоздаёт поле при внешней смене выбора
          // (асинхронный предвыбор, сохранение контекста после finishShift)
          key: ValueKey<String?>(selectedOrganizationId),
          initialValue: selectedOrganizationId,
          isExpanded: true,
          disabledHint: const Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            ),
          ),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          items: [
            for (final org in organizations)
              DropdownMenuItem<String>(value: org.id, child: Text(org.name)),
          ],
          onChanged: selectedOrganizationId == null
              ? null
              : (value) {
                  if (value != null) onChanged(value);
                },
        ),
      ],
    );
  }
}
