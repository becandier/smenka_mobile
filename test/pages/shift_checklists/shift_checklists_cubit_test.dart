import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smenka_mobile/core/bloc/section_data.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/checklist/_checklist.dart';
import 'package:smenka_mobile/pages/shift_checklists/cubit/shift_checklists_cubit.dart';

class _MockChecklistRepository extends Mock implements ChecklistRepository {}

ChecklistInstance _instance(ChecklistInstanceStatus status) =>
    ChecklistInstance(
      id: 'ci1',
      name: 'Открытие смены',
      type: ChecklistType.shiftStart,
      isRequired: true,
      status: status,
      itemsSummary: ChecklistItemsSummary(
        total: 1,
        completed: status == ChecklistInstanceStatus.completed ? 1 : 0,
      ),
      createdAt: DateTime.utc(2026, 12, 8, 9),
    );

/// Экран чек-листов смены перечитывает список, если чек-лист заполнили с
/// другого экрана (ревью авторизации, п.7: уведомление `checklist_reminder`
/// открывает заполнение поверх него).
void main() {
  late _MockChecklistRepository repository;
  late StreamController<String> changes;

  setUp(() {
    repository = _MockChecklistRepository();
    changes = StreamController<String>.broadcast();
    when(
      () => repository.shiftChecklistsChanged,
    ).thenAnswer((_) => changes.stream);
  });

  tearDown(() => changes.close());

  void stubChecklists(ChecklistInstanceStatus status) {
    when(() => repository.getShiftChecklists('s1')).thenAnswer(
      (_) async => Task<List<ChecklistInstance>>.success([_instance(status)]),
    );
  }

  test('сигнал по своей смене → список перечитан', () {
    fakeAsync((async) {
      stubChecklists(ChecklistInstanceStatus.incomplete);
      final cubit = ShiftChecklistsCubit(
        shiftId: 's1',
        checklistRepository: repository,
      );
      async.flushMicrotasks();
      expect(
        cubit.state.instances.data?.single.status,
        ChecklistInstanceStatus.incomplete,
      );

      // Чек-лист заполнен из уведомления.
      stubChecklists(ChecklistInstanceStatus.completed);
      changes.add('s1');
      async.elapse(ShiftChecklistsChanges.debounce);

      expect(
        cubit.state.instances.data?.single.status,
        ChecklistInstanceStatus.completed,
      );
      verify(() => repository.getShiftChecklists('s1')).called(2);

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test('сигнал по другой смене и после закрытия → без запроса', () {
    fakeAsync((async) {
      stubChecklists(ChecklistInstanceStatus.incomplete);
      final cubit = ShiftChecklistsCubit(
        shiftId: 's1',
        checklistRepository: repository,
      );
      async.flushMicrotasks();

      changes.add('s2');
      async.elapse(ShiftChecklistsChanges.debounce * 2);
      unawaited(cubit.close());
      async.flushMicrotasks();
      changes.add('s1');
      async.elapse(ShiftChecklistsChanges.debounce * 2);

      verify(() => repository.getShiftChecklists('s1')).called(1);
    });
  });

  // Повторное ревью авторизации, п.4.
  group('гонка ответов и фоновые сбои', () {
    test(
      'ответ ранней загрузки, пришедший позже свежей, игнорируется',
      () async {
        final stale = Completer<Task<List<ChecklistInstance>>>();
        final fresh = Completer<Task<List<ChecklistInstance>>>();
        final responses = [stale.future, fresh.future];
        when(
          () => repository.getShiftChecklists('s1'),
        ).thenAnswer((_) => responses.removeAt(0));
        final cubit = ShiftChecklistsCubit(
          shiftId: 's1',
          checklistRepository: repository,
        );

        final reload = cubit.loadChecklists();
        fresh.complete(
          Task.success([_instance(ChecklistInstanceStatus.completed)]),
        );
        await reload;
        stale.complete(
          Task.success([_instance(ChecklistInstanceStatus.incomplete)]),
        );
        await pumpEventQueue();

        expect(
          cubit.state.instances.data?.single.status,
          ChecklistInstanceStatus.completed,
        );
        await cubit.close();
      },
    );

    test('сбой перечитывания по сигналу → список на экране остаётся, без '
        'лоадера и ошибки', () {
      fakeAsync((async) {
        stubChecklists(ChecklistInstanceStatus.incomplete);
        final cubit = ShiftChecklistsCubit(
          shiftId: 's1',
          checklistRepository: repository,
        );
        async.flushMicrotasks();
        final shown = cubit.state.instances;

        when(() => repository.getShiftChecklists('s1')).thenAnswer(
          (_) async => const Task<List<ChecklistInstance>>.failure(
            ApiException.network(message: 'offline'),
          ),
        );
        final states = <SectionData<List<ChecklistInstance>>>[];
        final sub = cubit.stream.listen((s) => states.add(s.instances));
        changes.add('s1');
        async.elapse(ShiftChecklistsChanges.debounce);

        expect(states, isEmpty);
        expect(cubit.state.instances, shown);

        unawaited(sub.cancel());
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('сбой фонового перечитывания, перебившего загрузку экрана, → '
        'ошибка, а не вечный лоадер', () {
      fakeAsync((async) {
        stubChecklists(ChecklistInstanceStatus.incomplete);
        final cubit = ShiftChecklistsCubit(
          shiftId: 's1',
          checklistRepository: repository,
        );
        async.flushMicrotasks();

        final pending = Completer<Task<List<ChecklistInstance>>>();
        when(
          () => repository.getShiftChecklists('s1'),
        ).thenAnswer((_) => pending.future);
        unawaited(cubit.loadChecklists());
        expect(cubit.state.instances.isLoading, isTrue);

        when(() => repository.getShiftChecklists('s1')).thenAnswer(
          (_) async => const Task<List<ChecklistInstance>>.failure(
            ApiException.network(message: 'offline'),
          ),
        );
        changes.add('s1');
        async.elapse(ShiftChecklistsChanges.debounce);

        expect(cubit.state.instances.isLoading, isFalse);
        expect(cubit.state.instances.error, isNotNull);

        pending.complete(
          Task.success([_instance(ChecklistInstanceStatus.completed)]),
        );
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });
  });
}
