import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/checklist/_checklist.dart';
import 'package:smenka_mobile/data/domain/notification/_notification.dart';
import 'package:smenka_mobile/pages/notifications/notification_target.dart';

/// Разбор уведомлений в цель перехода (`checklist_notifications/mobile.md`,
/// «Тесты»: навигация по каждому новому типу, включая отсутствующий или битый
/// payload — без падения, только отметка прочитанным).
///
/// `null` от [resolveNotificationTarget] означает «перехода нет»: страница
/// ленты в любом случае сначала отмечает уведомление прочитанным
/// (`NotificationsPage` → `markRead`, затем `navigateForNotification`).
AppNotification _notification(
  String type,
  Map<String, dynamic>? payload, {
  String? organizationId,
}) => AppNotification(
  id: 'n1',
  type: type,
  title: 'Заголовок',
  isRead: false,
  createdAt: DateTime.utc(2026, 12, 8, 9),
  organizationId: organizationId,
  payload: payload,
);

/// Payload по `backend.md` фичи `penalty_notifications`: организации в нём
/// нет, она приходит в `organization_id` самого уведомления.
Map<String, dynamic> _penaltyPayload(String action) => {
  'penalty_id': 'penalty-1',
  'action': action,
  'amount_minor': 50000,
  'currency': 'RUB',
  'occurred_at': '2026-12-09T08:00:00+00:00',
};

/// Payload по `backend.md` фичи `checklist_notifications`.
Map<String, dynamic> _checklistPayload({
  Object? shiftId = 'shift-1',
  Object? instanceIds = const ['instance-1'],
  Object? organizationId = 'org-1',
}) => {
  'organization_id': organizationId,
  'shift_id': shiftId,
  'checklist_instance_ids': instanceIds,
  'template_ids': ['template-1'],
  'employee_user_id': 'user-1',
  'employee_member_id': 'member-1',
};

ChecklistInstanceDetail _detail({required bool fillAllowed}) =>
    ChecklistInstanceDetail(
      id: 'instance-1',
      name: 'Открытие',
      type: ChecklistType.shiftStart,
      isRequired: true,
      status: ChecklistInstanceStatus.pending,
      createdAt: DateTime.utc(2026, 12, 8, 9),
      items: const [],
      fillAllowed: fillAllowed,
    );

void main() {
  group('checklist_reminder', () {
    test('валидный payload → заполнение чек-листа по shift_id и первому '
        'экземпляру', () {
      final target = resolveNotificationTarget(
        _notification(
          'checklist_reminder',
          _checklistPayload(instanceIds: ['instance-1', 'instance-2']),
        ),
      );

      expect(
        target,
        isA<ChecklistFillTarget>()
            .having((t) => t.shiftId, 'shiftId', 'shift-1')
            .having((t) => t.instanceId, 'instanceId', 'instance-1')
            .having((t) => t.organizationId, 'organizationId', 'org-1'),
      );
    });

    test('organization_id нет или не строка → переход без организации', () {
      for (final organizationId in [null, 42, '']) {
        final target = resolveNotificationTarget(
          _notification(
            'checklist_reminder',
            _checklistPayload(organizationId: organizationId),
          ),
        );
        expect(
          target,
          isA<ChecklistFillTarget>().having(
            (t) => t.organizationId,
            'organizationId',
            isNull,
          ),
          reason: 'organization_id = $organizationId',
        );
      }
    });

    final brokenPayloads = <String, Map<String, dynamic>?>{
      'payload отсутствует': null,
      'пустой payload': {},
      'нет shift_id': _checklistPayload()..remove('shift_id'),
      'shift_id не строка': _checklistPayload(shiftId: 123),
      'пустой shift_id': _checklistPayload(shiftId: ''),
      'нет checklist_instance_ids': _checklistPayload()
        ..remove('checklist_instance_ids'),
      'пустой список экземпляров': _checklistPayload(instanceIds: const []),
      'checklist_instance_ids не список': _checklistPayload(
        instanceIds: 'instance-1',
      ),
      'id экземпляра не строка': _checklistPayload(instanceIds: const [7]),
      'пустой id экземпляра': _checklistPayload(instanceIds: const ['']),
    };
    for (final MapEntry(key: name, value: payload) in brokenPayloads.entries) {
      test('битый payload ($name) → без перехода, без падения', () {
        expect(
          resolveNotificationTarget(
            _notification('checklist_reminder', payload),
          ),
          isNull,
        );
      });
    }
  });

  group('penalty_changed', () {
    for (final action in ['created', 'updated', 'deleted', 'restored']) {
      test('$action с organization_id → «Мои штрафы» этой организации', () {
        expect(
          resolveNotificationTarget(
            _notification(
              'penalty_changed',
              _penaltyPayload(action),
              organizationId: 'org-1',
            ),
          ),
          isA<MyPenaltiesTarget>().having((t) => t.orgId, 'orgId', 'org-1'),
        );
      });
    }

    test('payload не нужен для перехода: отсутствует или битый → всё равно '
        '«Мои штрафы»', () {
      for (final payload in <Map<String, dynamic>?>[
        null,
        {},
        {'penalty_id': 1, 'action': 7},
      ]) {
        expect(
          resolveNotificationTarget(
            _notification('penalty_changed', payload, organizationId: 'org-2'),
          ),
          isA<MyPenaltiesTarget>().having((t) => t.orgId, 'orgId', 'org-2'),
          reason: 'payload = $payload',
        );
      }
    });

    test('organization_id нет или пустой → без перехода, только отметка '
        'прочитанным', () {
      for (final organizationId in [null, '']) {
        expect(
          resolveNotificationTarget(
            _notification(
              'penalty_changed',
              _penaltyPayload('created'),
              organizationId: organizationId,
            ),
          ),
          isNull,
          reason: 'organization_id = $organizationId',
        );
      }
    });

    test('organization_id только в payload не используется', () {
      expect(
        resolveNotificationTarget(
          _notification('penalty_changed', {
            ..._penaltyPayload('created'),
            'organization_id': 'org-1',
          }),
        ),
        isNull,
      );
    });
  });

  // Руководителям: журнала чек-листов в мобилке нет — только отметка
  // прочитанным при любом payload.
  for (final type in ['checklist_overdue', 'checklist_incomplete']) {
    group(type, () {
      final payloads = <String, Map<String, dynamic>?>{
        'валидный payload': _checklistPayload(),
        'payload отсутствует': null,
        'битый payload': {'shift_id': 1, 'checklist_instance_ids': 'x'},
      };
      for (final MapEntry(key: name, value: payload) in payloads.entries) {
        test('$name → без перехода', () {
          expect(
            resolveNotificationTarget(_notification(type, payload)),
            isNull,
          );
        });
      }
    });
  }

  group('прежние типы сохраняют переходы', () {
    test('test_assigned → прохождение теста', () {
      expect(
        resolveNotificationTarget(
          _notification('test_assigned', {'assignment_id': 'a-1'}),
        ),
        isA<TestAttemptTarget>().having(
          (t) => t.assignmentId,
          'assignmentId',
          'a-1',
        ),
      );
      expect(
        resolveNotificationTarget(
          _notification('test_assigned', {'assignment_id': 1}),
        ),
        isNull,
      );
    });

    test('shift_manual_changed → деталь смены, кроме deleted', () {
      expect(
        resolveNotificationTarget(
          _notification('shift_manual_changed', {
            'shift_id': 's-1',
            'action': 'updated',
          }),
        ),
        isA<ShiftDetailTarget>().having((t) => t.shiftId, 'shiftId', 's-1'),
      );
      expect(
        resolveNotificationTarget(
          _notification('shift_manual_changed', {
            'shift_id': 's-1',
            'action': 'deleted',
          }),
        ),
        isNull,
      );
      expect(
        resolveNotificationTarget(_notification('shift_manual_changed', null)),
        isNull,
      );
    });

    test('payroll_adjustment_changed → мои начисления', () {
      expect(
        resolveNotificationTarget(
          _notification('payroll_adjustment_changed', null),
        ),
        isA<MyAdjustmentsTarget>(),
      );
    });

    test('незнакомый тип → без перехода', () {
      expect(
        resolveNotificationTarget(
          _notification('future_type', _checklistPayload()),
        ),
        isNull,
      );
    });
  });

  group('decideChecklistReminder', () {
    test('fill_allowed → открыть заполнение', () {
      expect(
        decideChecklistReminder(Task.success(_detail(fillAllowed: true))),
        isA<ChecklistReminderOpenFill>(),
      );
    });

    test('смена закрыта и окно дозаполнения прошло → SHIFT_FINISHED и '
        'история', () {
      expect(
        decideChecklistReminder(Task.success(_detail(fillAllowed: false))),
        isA<ChecklistReminderUnavailable>().having(
          (d) => d.code,
          'code',
          'SHIFT_FINISHED',
        ),
      );
    });

    test('чек-лист недоступен по коду ошибки → её код и история', () {
      for (final code in [
        'SHIFT_NOT_FOUND',
        'INSTANCE_NOT_FOUND',
        'FORBIDDEN',
        'ORG_NOT_FOUND',
        'MEMBER_NOT_FOUND',
        'SHIFT_FINISHED',
      ]) {
        expect(
          decideChecklistReminder(
            Task.failure(
              ApiException.server(message: 'Не найдено', code: code),
            ),
          ),
          isA<ChecklistReminderUnavailable>()
              .having((d) => d.code, 'code', code)
              .having((d) => d.message, 'message', 'Не найдено'),
        );
      }
    });

    test('сбой без признака недоступности (5xx на выкладке, INTERNAL_ERROR, '
        'незнакомый код) → только сообщение, без перехода', () {
      final failures = <ApiException>[
        const ApiException.server(message: 'Bad Gateway'),
        const ApiException.server(message: 'Ошибка', code: 'INTERNAL_ERROR'),
        const ApiException.server(message: 'Что-то новое', code: 'NEW_CODE'),
        const ApiException.validation(
          message: 'Неверный id',
          errors: {},
          code: 'VALIDATION_ERROR',
        ),
      ];
      for (final failure in failures) {
        expect(
          decideChecklistReminder(Task.failure(failure)),
          isA<ChecklistReminderLoadFailed>()
              .having((d) => d.code, 'code', failure.code)
              .having((d) => d.message, 'message', failure.message),
          reason: '$failure',
        );
      }
    });

    test('сетевой сбой → только сообщение, без перехода в историю', () {
      expect(
        decideChecklistReminder(
          const Task.failure(ApiException.network(message: 'нет сети')),
        ),
        isA<ChecklistReminderLoadFailed>().having(
          (d) => d.message,
          'message',
          'нет сети',
        ),
      );
    });
  });

  group('decidePushOpen (web_push)', () {
    test('своё уведомление с переходом → туда же, что из ленты', () {
      final notification = _notification('test_assigned', {
        'assignment_id': 'a-1',
      });

      expect(
        decidePushOpen(Task.success(notification)),
        isA<PushOpenTarget>().having(
          (d) => d.notification,
          'notification',
          notification,
        ),
      );
    });

    test('penalty_changed с организацией → «Мои штрафы», без неё → '
        'лента', () {
      final withOrg = _notification(
        'penalty_changed',
        _penaltyPayload('created'),
        organizationId: 'org-1',
      );
      final withoutOrg = _notification(
        'penalty_changed',
        _penaltyPayload('created'),
      );

      expect(
        decidePushOpen(Task.success(withOrg)),
        isA<PushOpenTarget>().having(
          (d) => d.notification,
          'notification',
          withOrg,
        ),
      );
      expect(
        decidePushOpen(Task.success(withoutOrg)),
        isA<PushOpenFeed>().having((d) => d.error, 'error', isNull),
      );
    });

    test('информационное уведомление → лента без сообщения', () {
      final notification = _notification('checklist_overdue', null);

      expect(
        decidePushOpen(Task.success(notification)),
        isA<PushOpenFeed>().having((d) => d.error, 'error', isNull),
      );
    });

    test('чужое или удалённое (NOTIFICATION_NOT_FOUND) → лента молча', () {
      expect(
        decidePushOpen(
          const Task.failure(
            ApiException.server(
              message: 'Уведомление не найдено',
              code: 'NOTIFICATION_NOT_FOUND',
            ),
          ),
        ),
        isA<PushOpenFeed>().having((d) => d.error, 'error', isNull),
      );
    });

    test('сеть или 5xx → лента и сообщение об ошибке', () {
      const failure = ApiException.network(
        message: 'Нет сети',
        code: 'NETWORK_ERROR',
      );

      expect(
        decidePushOpen(const Task.failure(failure)),
        isA<PushOpenFeed>().having((d) => d.error, 'error', failure),
      );
    });
  });
}
