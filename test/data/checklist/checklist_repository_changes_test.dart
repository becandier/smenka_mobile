import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/checklist/_checklist.dart';
import 'package:smenka_mobile/data/infrastructure/checklist/datasource/checklist_datasource.dart';
import 'package:smenka_mobile/data/infrastructure/checklist/datasource/dto/_dto.dart';
import 'package:smenka_mobile/data/infrastructure/checklist/repositories/checklist_repository_impl.dart';

class _MockChecklistDataSource extends Mock implements ChecklistDataSource {}

class _MockChecklistRepository extends Mock implements ChecklistRepository {}

const _item = ChecklistInstanceItemDto(
  id: 'i1',
  text: 'Проверить кассу',
  isRequired: true,
  position: 0,
  isCompleted: true,
  changeCount: 1,
);

const _photo = ChecklistItemPhotoDto(id: 'p1', fileId: 'f1', position: 0);

/// Сигнал «чек-листы смены изменились» (ревью авторизации, п.7): по нему
/// плитка вкладки «Смена», экран чек-листов смены и блок окна дозаполнения
/// перечитывают данные, если чек-лист заполнили с другого экрана —
/// например, из уведомления `checklist_reminder`.
void main() {
  group('ChecklistRepositoryImpl.shiftChecklistsChanged', () {
    late _MockChecklistDataSource dataSource;
    late ChecklistRepositoryImpl repository;
    late List<String> changes;
    late StreamSubscription<String> subscription;

    setUp(() {
      dataSource = _MockChecklistDataSource();
      repository = ChecklistRepositoryImpl(dataSource: dataSource);
      changes = [];
      subscription = repository.shiftChecklistsChanged.listen(changes.add);
    });

    tearDown(() => subscription.cancel());

    test(
      'успешная отметка пункта, добавление и удаление фото → id смены',
      () async {
        when(
          () => dataSource.updateInstanceItem(
            's1',
            'ci1',
            'i1',
            isCompleted: true,
            comment: any(named: 'comment'),
          ),
        ).thenAnswer((_) async => _item);
        when(
          () => dataSource.addItemPhoto(
            's2',
            'ci1',
            'i1',
            fileId: 'f1',
            capturedAt: any(named: 'capturedAt'),
            latitude: any(named: 'latitude'),
            longitude: any(named: 'longitude'),
          ),
        ).thenAnswer((_) async => _photo);
        when(
          () => dataSource.deleteItemPhoto('s3', 'ci1', 'i1', 'p1'),
        ).thenAnswer((_) async {});

        await repository.updateInstanceItem(
          's1',
          'ci1',
          'i1',
          isCompleted: true,
        );
        await repository.addItemPhoto('s2', 'ci1', 'i1', fileId: 'f1');
        await repository.deleteItemPhoto('s3', 'ci1', 'i1', 'p1');
        await pumpEventQueue();

        expect(changes, ['s1', 's2', 's3']);
      },
    );

    test('неудачная правка и чтение — без сигнала', () async {
      when(
        () => dataSource.updateInstanceItem(
          any(),
          any(),
          any(),
          isCompleted: any(named: 'isCompleted'),
          comment: any(named: 'comment'),
        ),
      ).thenThrow(Exception('offline'));
      when(
        () => dataSource.getShiftChecklists(any()),
      ).thenAnswer((_) async => const []);

      final result = await repository.updateInstanceItem(
        's1',
        'ci1',
        'i1',
        isCompleted: true,
      );
      await repository.getShiftChecklists('s1');
      await pumpEventQueue();

      expect(result, isA<TaskFailure<ChecklistInstanceItem>>());
      expect(changes, isEmpty);
    });
  });

  group('shiftChecklistsChangedWhere', () {
    late StreamController<String> source;
    late _MockChecklistRepository repository;

    setUp(() {
      source = StreamController<String>.broadcast();
      repository = _MockChecklistRepository();
      when(
        () => repository.shiftChecklistsChanged,
      ).thenAnswer((_) => source.stream);
    });

    tearDown(() => source.close());

    test('только смены, прошедшие фильтр; пачка правок — одно событие', () {
      fakeAsync((async) {
        final events = <String>[];
        repository
            .shiftChecklistsChangedWhere((id) => id == 's1')
            .listen(events.add);

        // Отметки пункт за пунктом подряд.
        source
          ..add('s1')
          ..add('s2')
          ..add('s1');
        async.elapse(const Duration(milliseconds: 100));
        source.add('s1');
        async.elapse(const Duration(milliseconds: 100));
        expect(events, isEmpty);

        async.elapse(ShiftChecklistsChanges.debounce);
        expect(events, ['s1']);

        // Чужая смена сигнала не даёт.
        source.add('s2');
        async.elapse(ShiftChecklistsChanges.debounce * 2);
        expect(events, ['s1']);
      });
    });
  });
}
