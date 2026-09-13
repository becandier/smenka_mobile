import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/core/theme/app_theme.dart';
import 'package:smenka_mobile/data/domain/file_storage/_file_storage.dart';
import 'package:smenka_mobile/l10n/app_localizations.dart';
import 'package:smenka_mobile/widgets/storage_image.dart';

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

  Widget harness() {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ru'),
      home: RepositoryProvider<FilesRepository>.value(
        value: filesRepo,
        child: const Scaffold(
          body: StorageImage(fileId: 'f1', width: 72, height: 72),
        ),
      ),
    );
  }

  testWidgets(
    '410 FILE_PURGED при перезапросе ссылки → заглушка «Удалено», без ретрая',
    (tester) async {
      when(() => filesRepo.getFile('f1')).thenAnswer(
        (_) async => const Task<StoredFile>.failure(
          ApiException.server(message: 'Файл удалён', code: 'FILE_PURGED'),
        ),
      );

      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();

      expect(find.text(l10n.checklistPhotoPurgedLabel), findsOneWidget);
      // Заглушка «Удалено» — не общее состояние ошибки: кнопки повтора нет.
      expect(find.byIcon(Icons.refresh), findsNothing);
      verify(() => filesRepo.getFile('f1')).called(1);
    },
  );

  testWidgets(
    'прочие коды ошибки — общее состояние с кнопкой повтора, как раньше',
    (tester) async {
      when(() => filesRepo.getFile('f1')).thenAnswer(
        (_) async => const Task<StoredFile>.failure(
          ApiException.server(
            message: 'Хранилище недоступно',
            code: 'STORAGE_UNAVAILABLE',
          ),
        ),
      );

      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.refresh), findsOneWidget);
      expect(find.text(l10n.checklistPhotoPurgedLabel), findsNothing);
    },
  );
}
