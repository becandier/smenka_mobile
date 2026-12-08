import 'package:rxdart/rxdart.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/checklist/models/_models.dart';

/// Чтение чек-листов: эффективные шаблоны участника (read-only просмотр в
/// member_detail) и экземпляры чек-листов в смене (заполнение сотрудником).
///
/// Управление шаблонами (создание/правка/назначение ролям/overrides) вынесено
/// в веб-админку.
abstract class ChecklistRepository {
  Future<Task<List<EffectiveChecklistTemplate>>> getEffectiveTemplates(
    String orgId,
    String userId,
  );

  // Shift instances

  Future<Task<List<ChecklistInstance>>> getShiftChecklists(String shiftId);

  /// Чек-листы смены изменились в этом приложении: отмечен пункт, добавлено
  /// или удалено фото. Значение — id смены.
  ///
  /// Экраны, которые показывают чек-листы смены, перечитывают их по этому
  /// сигналу: заполнение могло идти с другого экрана — например, из
  /// уведомления `checklist_reminder` поверх вкладки «Смена». Подписываться
  /// удобнее через [ShiftChecklistsChanges.shiftChecklistsChangedWhere].
  Stream<String> get shiftChecklistsChanged;

  Future<Task<ChecklistInstanceDetail>> getInstanceDetail(
    String shiftId,
    String instanceId,
  );

  Future<Task<ChecklistInstanceItem>> updateInstanceItem(
    String shiftId,
    String instanceId,
    String itemId, {
    required bool isCompleted,
    String? comment,
  });

  // Item photos (владелец активной смены)

  Future<Task<ChecklistItemPhoto>> addItemPhoto(
    String shiftId,
    String instanceId,
    String itemId, {
    required String fileId,
    DateTime? capturedAt,
    double? latitude,
    double? longitude,
  });

  Future<Task<void>> deleteItemPhoto(
    String shiftId,
    String instanceId,
    String itemId,
    String photoId,
  );
}

/// Подписка на [ChecklistRepository.shiftChecklistsChanged] для экранов.
extension ShiftChecklistsChanges on ChecklistRepository {
  /// Пачка правок подряд (пункт за пунктом) — одно событие, а не перечитывание
  /// списка на каждую отметку.
  static const debounce = Duration(milliseconds: 300);

  /// Изменения чек-листов смен, для которых [test] вернул `true` на момент
  /// изменения; пачка правок подряд — одно событие.
  Stream<String> shiftChecklistsChangedWhere(
    bool Function(String shiftId) test,
  ) => shiftChecklistsChanged.where(test).debounceTime(debounce);
}
