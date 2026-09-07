import 'package:flutter_test/flutter_test.dart';
import 'package:smenka_mobile/data/domain/work_schedule/models/_models.dart';

WorkSchedule _schedule({
  required DateTime nextStartAt,
  required DateTime nextEndAt,
  String startTime = '07:00',
  String endTime = '18:00',
  bool crossesMidnight = false,
}) {
  return WorkSchedule(
    id: 'schedule-1',
    name: 'Смена',
    startTime: startTime,
    endTime: endTime,
    durationMinutes: nextEndAt.difference(nextStartAt).inMinutes,
    crossesMidnight: crossesMidnight,
    nextStartAt: nextStartAt,
    nextEndAt: nextEndAt,
    isCurrent: false,
    startsInMinutes: 0,
  );
}

void main() {
  group('weekday schedule windows returned by the API', () {
    test('обычный день использует базовое окно из next_*', () {
      final schedule = _schedule(
        nextStartAt: DateTime.utc(2026, 9, 7, 4),
        nextEndAt: DateTime.utc(2026, 9, 7, 15),
      );

      final schedules = MySchedules(
        items: [schedule],
        total: 1,
        requireSchedule: true,
      );

      expect(schedules.startableSchedulesAt(DateTime.utc(2026, 9, 7, 8)), [
        schedule,
      ]);
    });

    test('субботний override определяется серверным next_* окном', () {
      final schedule = _schedule(
        startTime: '09:00',
        endTime: '19:00',
        nextStartAt: DateTime.utc(2026, 9, 5, 6),
        nextEndAt: DateTime.utc(2026, 9, 5, 16),
      );

      final startable = MySchedules(
        items: [schedule],
        total: 1,
        requireSchedule: true,
      ).startableSchedulesAt(DateTime.utc(2026, 9, 5, 7));

      expect(startable.single.nextStartAt, DateTime.utc(2026, 9, 5, 6));
      expect(startable.single.nextEndAt, DateTime.utc(2026, 9, 5, 16));
    });

    test('выходной день представлен пустым набором стартуемых графиков', () {
      const schedules = MySchedules(items: [], total: 0, requireSchedule: true);

      expect(
        schedules.startableSchedulesAt(DateTime.utc(2026, 9, 6, 10)),
        isEmpty,
      );
    });

    test('ночное окно доступно после полуночи следующего дня', () {
      final schedule = _schedule(
        startTime: '23:00',
        endTime: '07:00',
        crossesMidnight: true,
        nextStartAt: DateTime.utc(2026, 9, 5, 20),
        nextEndAt: DateTime.utc(2026, 9, 6, 4),
      );

      final startable = MySchedules(
        items: [schedule],
        total: 1,
        requireSchedule: true,
      ).startableSchedulesAt(DateTime.utc(2026, 9, 6, 1));

      expect(startable, [schedule]);
    });

    test('граница недели не открывает уже завершившееся окно', () {
      final schedule = _schedule(
        nextStartAt: DateTime.utc(2026, 9, 7, 4),
        nextEndAt: DateTime.utc(2026, 9, 7, 15),
      );
      final schedules = MySchedules(
        items: [schedule],
        total: 1,
        requireSchedule: true,
      );

      expect(
        schedules.startableSchedulesAt(DateTime.utc(2026, 9, 6, 23)),
        isEmpty,
      );
      expect(schedules.startableSchedulesAt(DateTime.utc(2026, 9, 7, 4)), [
        schedule,
      ]);
    });
  });
}
