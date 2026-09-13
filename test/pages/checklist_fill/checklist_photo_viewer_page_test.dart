import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/theme/app_theme.dart';
import 'package:smenka_mobile/core/time/app_time.dart';
import 'package:smenka_mobile/data/domain/checklist/_checklist.dart';
import 'package:smenka_mobile/data/domain/file_storage/_file_storage.dart';
import 'package:smenka_mobile/l10n/app_localizations.dart';
import 'package:smenka_mobile/pages/checklist_fill/view/checklist_photo_viewer_page.dart';

class _MockFilesRepository extends Mock implements FilesRepository {}

void main() {
  late AppLocalizations l10n;
  late _MockFilesRepository filesRepo;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('ru'));
  });

  setUp(() {
    filesRepo = _MockFilesRepository();
  });

  Widget harness(List<ChecklistItemPhoto> photos, {int initialIndex = 0}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: RepositoryProvider<FilesRepository>.value(
        value: filesRepo,
        child: ChecklistPhotoViewerPage(
          photos: photos,
          initialIndex: initialIndex,
          isAddedSemantics: false,
          timeContext: const AppTimeContext.device(),
        ),
      ),
    );
  }

  testWidgets(
    'удалённое по сроку фото в просмотре — заглушка, а не ошибка загрузки',
    (tester) async {
      final purged = ChecklistItemPhoto(
        id: 'p1',
        fileId: 'f1',
        position: 0,
        capturedAt: DateTime.parse('2026-08-25T06:12:03Z'),
        purgedAt: DateTime.parse('2026-09-24T02:00:41Z'),
      );

      await tester.pumpWidget(harness([purged]));
      await tester.pumpAndSettle();

      expect(find.text(l10n.checklistPhotoPurgedLabel), findsOneWidget);
      // StorageImage для покрытого свайпом purged-фото не создаётся —
      // GET /files/{file_id} за свежей ссылкой не вызывается.
      verifyNever(() => filesRepo.getFile(any()));
    },
  );

  testWidgets(
    'живое фото (purged_at == null) — обычный показ через StorageImage',
    (tester) async {
      when(() => filesRepo.getFile('f1')).thenAnswer(
        (_) async => const Task<StoredFile>.failure(
          ApiException.server(message: 'x', code: 'STORAGE_UNAVAILABLE'),
        ),
      );

      final live = ChecklistItemPhoto(
        id: 'p1',
        fileId: 'f1',
        position: 0,
        capturedAt: DateTime.parse('2026-08-25T06:12:03Z'),
      );

      await tester.pumpWidget(harness([live]));
      await tester.pumpAndSettle();

      // Заглушки удаления нет — обычная деградация storage (перезапрос
      // ссылки), поведение StorageImage не меняется.
      expect(find.text(l10n.checklistPhotoPurgedLabel), findsNothing);
      verify(() => filesRepo.getFile('f1')).called(1);
    },
  );
}
