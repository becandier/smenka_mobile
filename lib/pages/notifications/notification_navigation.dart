import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/router/app_modals.dart';
import 'package:smenka_mobile/core/router/app_router.dart';
import 'package:smenka_mobile/data/domain/checklist/_checklist.dart';
import 'package:smenka_mobile/data/domain/notification/_notification.dart';
import 'package:smenka_mobile/data/domain/organization/repositories/organization_repository.dart';
import 'package:smenka_mobile/data/domain/shift/repositories/shift_repository.dart';
import 'package:smenka_mobile/l10n/error_localization.dart';
import 'package:smenka_mobile/l10n/localization_extension.dart';
import 'package:smenka_mobile/pages/notifications/notification_target.dart';
import 'package:smenka_mobile/shared/notifications/_notifications.dart';

/// Переход по тапу на уведомление. Разбор `type`/`payload` — в
/// [resolveNotificationTarget] (чистая логика, покрыта тестами); здесь —
/// только исполнение через роутер. Новый тип уведомления добавляется новой
/// целью там и новым `case` здесь.
///
/// Нет цели (незнакомый или информационный тип, битый payload) — ничего не
/// открываем: уведомление уже помечено прочитанным вызывающей стороной.
Future<void> navigateForNotification(
  BuildContext context,
  AppNotification notification,
) async {
  switch (resolveNotificationTarget(notification)) {
    case TestAttemptTarget(:final assignmentId):
      unawaited(
        context.router.root.push(TestAttemptRoute(assignmentId: assignmentId)),
      );
    case ShiftDetailTarget(:final shiftId):
      await _navigateToShift(context, shiftId);
    case MyAdjustmentsTarget():
      await _navigateToAdjustments(context);
    case MyPenaltiesTarget(:final orgId):
      unawaited(context.router.root.push(MyPenaltiesRoute(orgId: orgId)));
    case final ChecklistFillTarget target:
      await _navigateToChecklistFill(context, target);
    case null:
      break;
  }
}

/// Открытие уведомления по нажатию на push (`web_push`): своё уведомление
/// отмечается прочитанным и ведёт туда же, куда нажатие в ленте; чужое,
/// информационное или не загрузившееся — в ленту. Решение — в
/// [decidePushOpen] (покрыто тестами), здесь только исполнение.
///
/// [context] — контекст под роутером (шелл `MainRouterPage`): сюда попадают
/// только после входа.
Future<void> openNotificationFromPush(
  BuildContext context,
  String notificationId,
) async {
  final result = await context.read<NotificationRepository>().getNotification(
    notificationId,
  );
  if (!context.mounted) return;

  final notification = result.dataOrNull;
  if (notification != null && !notification.isRead) {
    unawaited(
      context.read<NotificationsCubit>().markRead(
        notification.id,
        isUnread: true,
      ),
    );
  }
  switch (decidePushOpen(result)) {
    case PushOpenTarget(:final notification):
      await navigateForNotification(context, notification);
    case PushOpenFeed(:final error):
      if (error != null) {
        context.modals.showError(
          localizedErrorMessage(
            context,
            code: error.code,
            fallback: error.message,
          ),
        );
      }
      // navigate, а не push: если лента уже открыта, второй не будет.
      unawaited(context.router.root.navigate(const NotificationsRoute()));
  }
}

/// Деталь смены (`shift_manual_changed`) открывается напрямую по id
/// (`GET /shifts/{shift_id}`, `shift_self_detail`) — `started_at` из payload
/// не участвует: если админ сдвинул начало смены после отправки уведомления,
/// старое время в payload не ломает переход.
Future<void> _navigateToShift(BuildContext context, String shiftId) async {
  final result = await context.read<ShiftRepository>().getShiftById(shiftId);
  if (!context.mounted) return;
  result.fold(
    onSuccess: (shift) =>
        unawaited(context.router.root.push(ShiftDetailRoute(shift: shift))),
    onFailure: (error) => context.modals.showError(
      localizedErrorMessage(context, code: error.code, fallback: error.message),
    ),
  );
}

/// «Мои начисления» — `payload = { adjustment_id, action, amount_minor,
/// occurred_at }` не несёт `organization_id` (см. `NotificationOut` бэка),
/// поэтому орг для перехода резолвится клиентом: единственная организация
/// сотрудника — открываем её начисления напрямую; несколько — просим
/// открыть «Мой заработок» вручную (однозначно определить нельзя без
/// орг-контекста в уведомлении).
Future<void> _navigateToAdjustments(BuildContext context) async {
  final result = await context.read<OrganizationRepository>().getAll();
  if (!context.mounted) return;
  final orgs = result.dataOrNull;
  if (orgs != null && orgs.length == 1) {
    unawaited(
      context.router.root.push(MyAdjustmentsRoute(orgId: orgs.first.id)),
    );
    return;
  }
  context.modals.showInfo(context.l10n.notificationOpenMyEarningsHint);
}

/// Напоминание о чек-листе (`checklist_reminder`). Сначала проверяем, можно
/// ли ещё заполнять (деталь экземпляра, серверный `fill_allowed`):
/// - можно — экран заполнения;
/// - нельзя (смена закрыта и окно дозаполнения прошло, смена/экземпляр
///   удалены) — сообщение по коду ошибки и история смен, где эта смена
///   видна целиком;
/// - сеть — только сообщение, повторный тап попробует снова.
Future<void> _navigateToChecklistFill(
  BuildContext context,
  ChecklistFillTarget target,
) async {
  final result = await context.read<ChecklistRepository>().getInstanceDetail(
    target.shiftId,
    target.instanceId,
  );
  if (!context.mounted) return;
  switch (decideChecklistReminder(result)) {
    case ChecklistReminderOpenFill():
      unawaited(
        context.router.root.push(
          ChecklistFillRoute(
            shiftId: target.shiftId,
            instanceId: target.instanceId,
            organizationId: target.organizationId,
          ),
        ),
      );
    case ChecklistReminderUnavailable(:final code, :final message):
      context.modals.showError(
        localizedErrorMessage(context, code: code, fallback: message),
      );
      unawaited(
        context.router.root.navigate(
          const MainRouterRoute(
            children: [
              HistoryTab(children: [ShiftHistoryRoute()]),
            ],
          ),
        ),
      );
    case ChecklistReminderLoadFailed(:final code, :final message):
      context.modals.showError(
        localizedErrorMessage(context, code: code, fallback: message),
      );
  }
}
