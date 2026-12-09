/// Разбор уведомления в цель перехода — чистая логика без роутера.
///
/// Отделена от `notification_navigation.dart` намеренно: роутер тянет
/// web-only библиотеки, которые не компилируются в `flutter test` (VM, см.
/// `test/core/router/app_router_test.dart`), а разбор payload нужно покрывать
/// тестами по каждому типу, включая битый payload.
library;

import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/checklist/models/_models.dart';
import 'package:smenka_mobile/data/domain/notification/models/_models.dart';

/// Известные значения `notification.type` (`backend.md` фич `notifications`,
/// `employee_tests`, `manual_time_entry`, `checklist_notifications`,
/// `penalty_notifications`).
enum _NotificationType {
  testAssigned('test_assigned'),
  shiftManualChanged('shift_manual_changed'),
  payrollAdjustmentChanged('payroll_adjustment_changed'),
  checklistReminder('checklist_reminder'),
  checklistOverdue('checklist_overdue'),
  checklistIncomplete('checklist_incomplete'),
  penaltyChanged('penalty_changed');

  const _NotificationType(this.value);

  final String value;

  /// Незнакомый (будущий) тип → `null`: такое уведомление только
  /// отмечается прочитанным.
  static _NotificationType? fromValue(String value) =>
      values.where((e) => e.value == value).firstOrNull;
}

/// Действие в payload уведомления `shift_manual_changed`
/// (`created | updated | deleted | restored`). Перехода нет только у
/// `deleted`: смена больше не читается ни одним эндпоинтом.
const _shiftDeletedAction = 'deleted';

/// Куда ведёт тап по уведомлению.
sealed class NotificationTarget {
  const NotificationTarget();
}

/// Прохождение назначенного теста (`test_assigned`).
final class TestAttemptTarget extends NotificationTarget {
  const TestAttemptTarget({required this.assignmentId});

  final String assignmentId;
}

/// Деталь своей смены (`shift_manual_changed`).
final class ShiftDetailTarget extends NotificationTarget {
  const ShiftDetailTarget({required this.shiftId});

  final String shiftId;
}

/// «Мои начисления» (`payroll_adjustment_changed`): payload не несёт
/// организацию, она резолвится при переходе.
final class MyAdjustmentsTarget extends NotificationTarget {
  const MyAdjustmentsTarget();
}

/// «Мои штрафы» организации [orgId] (`penalty_changed`).
final class MyPenaltiesTarget extends NotificationTarget {
  const MyPenaltiesTarget({required this.orgId});

  final String orgId;
}

/// Заполнение чек-листа в смене (`checklist_reminder`).
final class ChecklistFillTarget extends NotificationTarget {
  const ChecklistFillTarget({
    required this.shiftId,
    required this.instanceId,
    this.organizationId,
  });

  final String shiftId;
  final String instanceId;

  /// Организация смены — нужна экрану заполнения для загрузки фото.
  final String? organizationId;
}

/// Цель перехода по уведомлению или `null`, если перехода нет.
///
/// `null` — уведомление только отмечается прочитанным: незнакомый тип,
/// информационный тип (`checklist_overdue`/`checklist_incomplete` — у
/// руководителей в мобилке нет журнала чек-листов, текст целиком виден в
/// карточке), отсутствующий/битый payload или нет нужного
/// `organization_id` (`penalty_changed`).
NotificationTarget? resolveNotificationTarget(AppNotification notification) {
  final payload = notification.payload;
  switch (_NotificationType.fromValue(notification.type)) {
    case _NotificationType.testAssigned:
      if (payload case {
        'assignment_id': final String assignmentId,
      } when assignmentId.isNotEmpty) {
        return TestAttemptTarget(assignmentId: assignmentId);
      }
      return null;
    case _NotificationType.shiftManualChanged:
      if (payload case {
        'shift_id': final String shiftId,
      } when shiftId.isNotEmpty && payload['action'] != _shiftDeletedAction) {
        return ShiftDetailTarget(shiftId: shiftId);
      }
      return null;
    case _NotificationType.payrollAdjustmentChanged:
      return const MyAdjustmentsTarget();
    case _NotificationType.checklistReminder:
      // Payload: `{organization_id, shift_id, checklist_instance_ids: [..],
      // ...}`; у напоминания ровно один экземпляр — берём первый.
      if (payload case {
        'shift_id': final String shiftId,
        'checklist_instance_ids': [final String instanceId, ...],
      } when shiftId.isNotEmpty && instanceId.isNotEmpty) {
        final organizationId = payload['organization_id'];
        return ChecklistFillTarget(
          shiftId: shiftId,
          instanceId: instanceId,
          organizationId: organizationId is String && organizationId.isNotEmpty
              ? organizationId
              : null,
        );
      }
      return null;
    case _NotificationType.penaltyChanged:
      // Организация — из самого уведомления (`organization_id`), payload её
      // не несёт. Любое действие, включая `deleted`, ведёт в «Мои штрафы»:
      // снятого штрафа там уже нет — это ожидаемо (`penalty_notifications`).
      final organizationId = notification.organizationId;
      if (organizationId == null || organizationId.isEmpty) return null;
      return MyPenaltiesTarget(orgId: organizationId);
    case _NotificationType.checklistOverdue:
    case _NotificationType.checklistIncomplete:
    case null:
      return null;
  }
}

/// Код ошибки, которым сообщаем «время на дозаполнение истекло», когда
/// сервер отдал деталь с `fill_allowed = false`. Тот же код сервер вернул бы
/// на попытку заполнить такой чек-лист (`../docs/ERROR_FORMAT.md`).
const checklistFillClosedErrorCode = 'SHIFT_FINISHED';

/// Что делать по `checklist_reminder` после запроса детали экземпляра.
sealed class ChecklistReminderDecision {
  const ChecklistReminderDecision();
}

/// Чек-лист можно заполнять — открываем экран заполнения.
final class ChecklistReminderOpenFill extends ChecklistReminderDecision {
  const ChecklistReminderOpenFill();
}

/// Чек-лист недоступен (смена закрыта и окно дозаполнения прошло, смена или
/// экземпляр удалены, доступа нет) — сообщение по [code] и переход к истории
/// смен.
final class ChecklistReminderUnavailable extends ChecklistReminderDecision {
  const ChecklistReminderUnavailable({required this.code, this.message});

  final String code;

  /// Текст сервера — фолбэк, если для [code] нет локализации.
  final String? message;
}

/// Судить о доступности нельзя (сеть, 5xx во время выкладки,
/// `INTERNAL_ERROR`, незнакомый код) — только сообщение, без перехода;
/// повторный тап по уведомлению попробует снова.
final class ChecklistReminderLoadFailed extends ChecklistReminderDecision {
  const ChecklistReminderLoadFailed({required this.code, this.message});

  final String? code;
  final String? message;
}

/// Коды, по которым чек-лист из напоминания точно недоступен
/// (`../docs/ERROR_FORMAT.md`). `GET /shifts/{id}/checklists/{instance_id}`
/// отдаёт из них `SHIFT_NOT_FOUND`, `INSTANCE_NOT_FOUND` и `FORBIDDEN`;
/// `ORG_NOT_FOUND`/`MEMBER_NOT_FOUND` (организация удалена, участника
/// исключили) и `SHIFT_FINISHED` означают то же самое. Решение — только по
/// `error.code`: любой другой сбой не повод уводить пользователя в историю.
const _checklistUnavailableErrorCodes = {
  'SHIFT_NOT_FOUND',
  'INSTANCE_NOT_FOUND',
  'FORBIDDEN',
  'ORG_NOT_FOUND',
  'MEMBER_NOT_FOUND',
  checklistFillClosedErrorCode,
};

ChecklistReminderDecision decideChecklistReminder(
  Task<ChecklistInstanceDetail> result,
) => switch (result) {
  TaskSuccess(:final data) when data.fillAllowed =>
    const ChecklistReminderOpenFill(),
  TaskSuccess() => const ChecklistReminderUnavailable(
    code: checklistFillClosedErrorCode,
  ),
  TaskFailure(:final error) => switch (error.code) {
    final String code
        when error is! NetworkException &&
            _checklistUnavailableErrorCodes.contains(code) =>
      ChecklistReminderUnavailable(code: code, message: error.message),
    final code => ChecklistReminderLoadFailed(
      code: code,
      message: error.message,
    ),
  },
};

/// Уведомление не найдено среди своих: удалено или принадлежит другому
/// аккаунту (push пришёл аккаунту, который раньше входил на этом устройстве).
const notificationNotFoundErrorCode = 'NOTIFICATION_NOT_FOUND';

/// Что открыть по нажатию на push (`web_push`) после
/// `GET /notifications/{id}`. Своё уведомление (`result.dataOrNull`)
/// отмечается прочитанным в любом случае.
sealed class PushOpenDecision {
  const PushOpenDecision();
}

/// Своё уведомление с переходом — туда же, куда ведёт нажатие в ленте.
final class PushOpenTarget extends PushOpenDecision {
  const PushOpenTarget(this.notification);

  final AppNotification notification;
}

/// Открываем ленту: уведомление информационное (перехода нет, а в ленте его
/// текст виден целиком), чужое или удалено — без сообщения; не загрузилось
/// (сеть, 5xx) — с сообщением [error], в ленте есть повтор.
final class PushOpenFeed extends PushOpenDecision {
  const PushOpenFeed({this.error});

  final ApiException? error;
}

PushOpenDecision decidePushOpen(Task<AppNotification> result) =>
    switch (result) {
      TaskSuccess(:final data) when resolveNotificationTarget(data) != null =>
        PushOpenTarget(data),
      TaskSuccess() => const PushOpenFeed(),
      TaskFailure(:final error)
          when error.code == notificationNotFoundErrorCode =>
        const PushOpenFeed(),
      TaskFailure(:final error) => PushOpenFeed(error: error),
    };
