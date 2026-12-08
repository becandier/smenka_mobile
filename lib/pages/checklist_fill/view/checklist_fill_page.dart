import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smenka_mobile/core/constants/feature_statuses.dart';
import 'package:smenka_mobile/core/router/app_modals.dart';
import 'package:smenka_mobile/core/router/app_router.dart';
import 'package:smenka_mobile/core/services/geo_service.dart';
// Префикс: доменный PhotoSource (item.photoSource в _item_photos_section)
// соседствует с PhotoSource сервиса (аргумент addPhoto).
import 'package:smenka_mobile/core/services/photo_logger.dart';
import 'package:smenka_mobile/core/services/photo_picker_service.dart'
    as photo_picker;
import 'package:smenka_mobile/core/theme/colors/app_colors.dart.dart';
import 'package:smenka_mobile/core/time/app_time.dart';
import 'package:smenka_mobile/core/utils/duration_format.dart';
import 'package:smenka_mobile/data/domain/checklist/_checklist.dart';
import 'package:smenka_mobile/data/domain/file_storage/_file_storage.dart';
import 'package:smenka_mobile/l10n/error_localization.dart';
import 'package:smenka_mobile/l10n/localization_extension.dart';
import 'package:smenka_mobile/pages/checklist_fill/cubit/checklist_fill_cubit.dart';
import 'package:smenka_mobile/pages/checklist_fill/cubit/checklist_fill_state.dart';
import 'package:smenka_mobile/pages/checklist_fill/cubit/checklist_photo_draft.dart';
import 'package:smenka_mobile/widgets/purged_photo_tile.dart';
import 'package:smenka_mobile/widgets/section_data/_section_data.dart';
import 'package:smenka_mobile/widgets/storage_image.dart';

part '../widgets/_fill_item_tile.dart';
part '../widgets/_item_photos_section.dart';

@RoutePage()
class ChecklistFillPage extends StatelessWidget {
  const ChecklistFillPage({
    @pathParam required this.shiftId,
    @pathParam required this.instanceId,
    @queryParam this.organizationId,
    this.readOnly = false,
    super.key,
  });

  final String shiftId;
  final String instanceId;

  /// Организация смены — нужна для загрузки фото (`POST /files`). `null` на
  /// чужой/завершённой смене (read-only) допустим: мутации скрыты.
  ///
  /// Query-параметр (`?organizationId=`): переживает перезагрузку страницы на
  /// web — без него после F5 на прямой ссылке (уведомление, будущий
  /// `web_push`) фото, в том числе обязательное, не загрузить
  /// (checklist_notifications).
  final String? organizationId;

  /// Только просмотр (без редактирования пунктов и фото) — деталь чужой или
  /// завершённой смены.
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        // Один PhotoLogger на сервис и кубит — крошки/репорты фото (pick,
        // подготовка, штамп) уходят в Crashlytics одной цепочкой.
        final photoLogger = PhotoLogger();
        return ChecklistFillCubit(
          shiftId: shiftId,
          instanceId: instanceId,
          organizationId: organizationId,
          readOnly: readOnly,
          checklistRepository: context.read<ChecklistRepository>(),
          filesRepository: context.read<FilesRepository>(),
          geoService: GeoService(),
          photoPickerService: photo_picker.PhotoPickerService(
            logger: photoLogger,
          ),
          photoLogger: photoLogger,
        );
      },
      child: const _ChecklistFillView(),
    );
  }
}

class _ChecklistFillView extends StatelessWidget {
  const _ChecklistFillView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appColors = context.appColors;

    return MultiBlocListener(
      listeners: [
        BlocListener<ChecklistFillCubit, ChecklistFillState>(
          listenWhen: (p, c) => p.notice != c.notice && c.notice != null,
          listener: (context, state) {
            switch (state.notice) {
              case PhotoNotice.geoUnavailable:
                context.modals.showInfo(l10n.checklistPhotoGeoUnavailable);
              case PhotoNotice.shiftFinished:
                context.modals.showWarning(l10n.checklistPhotoShiftFinished);
              case null:
                break;
            }
            context.read<ChecklistFillCubit>().clearNotice();
          },
        ),
        BlocListener<ChecklistFillCubit, ChecklistFillState>(
          listenWhen: (p, c) =>
              p.actionErrorCode != c.actionErrorCode &&
              c.actionErrorCode != null,
          listener: (context, state) {
            context.modals.showError(
              localizedErrorMessage(context, code: state.actionErrorCode),
            );
            context.read<ChecklistFillCubit>().clearActionError();
          },
        ),
        BlocListener<ChecklistFillCubit, ChecklistFillState>(
          listenWhen: (p, c) =>
              p.saveError != c.saveError && c.saveError != null,
          listener: (context, state) {
            context.modals.showError(
              localizedErrorMessage(context, code: state.saveError),
            );
            context.read<ChecklistFillCubit>().clearSaveError();
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          // Прямой вход по ссылке (F5 на `/checklist-fill/...`, переход из
          // `web_push`): под экраном нет стека и стандартной «назад» не будет —
          // даём выход на главную.
          leading: context.router.canPop()
              ? null
              : IconButton(
                  tooltip: l10n.close,
                  icon: const Icon(Icons.close),
                  onPressed: () =>
                      context.router.root.replaceAll([const MainRouterRoute()]),
                ),
          title: BlocBuilder<ChecklistFillCubit, ChecklistFillState>(
            buildWhen: (p, c) => p.instance.data?.name != c.instance.data?.name,
            builder: (context, state) =>
                Text(state.instance.data?.name ?? l10n.checklistFillTitle),
          ),
          centerTitle: true,
        ),
        body:
            SectionDataWrapper<
              ChecklistFillCubit,
              ChecklistFillState,
              ChecklistInstanceDetail
            >(
              selector: (state) => state.instance,
              onRetry: () => context.read<ChecklistFillCubit>().loadInstance(),
              contentBuilder: (detail) {
                final sorted = [...detail.items]
                  ..sort((a, b) => a.position.compareTo(b.position));
                final completed = sorted.where((i) => i.isCompleted).length;

                return Column(
                  children: [
                    const _FillDeadlineBanner(),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 16,
                        right: 16,
                        top: 12,
                        bottom: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.task_alt,
                            color: appColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.shiftChecklistProgress(
                              completed,
                              sorted.length,
                            ),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: appColors.primary),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: sorted.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) =>
                            _FillItemTile(item: sorted[index]),
                      ),
                    ),
                  ],
                );
              },
            ),
      ),
    );
  }
}

/// Оставшееся время окна дозаполнения чек-листа (`checklist_grace_period`,
/// mobile.md п.3) — видна только пока `fillDeadlineAt` пришёл от сервера
/// (завершённая смена в открытом окне). Тикает по `fillRemaining`, который
/// кубит пересчитывает раз в секунду; это разница двух UTC-моментов, а не
/// настенное время, поэтому без `AppTime`.
class _FillDeadlineBanner extends StatelessWidget {
  const _FillDeadlineBanner();

  @override
  Widget build(BuildContext context) {
    final remaining = context.select<ChecklistFillCubit, Duration?>(
      (c) => c.state.fillRemaining,
    );
    if (remaining == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final colors = context.appColors;
    final minutesLeft = wholeMinutesCeil(remaining);

    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 8),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 18, color: colors.warning),
          const SizedBox(width: 8),
          Text(
            l10n.checklistGraceRemainingMinutes(minutesLeft),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.warning),
          ),
        ],
      ),
    );
  }
}
