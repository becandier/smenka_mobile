import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/checklist/_checklist.dart';
import 'package:smenka_mobile/pages/shift_checklists/cubit/shift_checklists_state.dart';

class ShiftChecklistsCubit extends Cubit<ShiftChecklistsState> {
  ShiftChecklistsCubit({
    required String shiftId,
    required ChecklistRepository checklistRepository,
  }) : _shiftId = shiftId,
       _checklistRepository = checklistRepository,
       super(const ShiftChecklistsState()) {
    // Чек-лист могли заполнить не с этого экрана — например, из
    // уведомления `checklist_reminder`, открытого поверх него.
    _changes = checklistRepository
        .shiftChecklistsChangedWhere((id) => id == shiftId)
        .listen((_) => _load(inBackground: true));
    loadChecklists();
  }

  final String _shiftId;
  final ChecklistRepository _checklistRepository;
  late final StreamSubscription<String> _changes;

  /// Номер последней загрузки: ответ более ранней, пришедший позже, не
  /// перетирает свежий список.
  int _loadId = 0;

  String get shiftId => _shiftId;

  Future<void> loadChecklists() => _load(inBackground: false);

  /// [inBackground] — перечитывание по сигналу изменения: список на экране
  /// не сменяется лоадером, а сетевой сбой — ошибкой.
  Future<void> _load({required bool inBackground}) async {
    final loadId = ++_loadId;
    if (!inBackground) {
      emit(state.copyWith(instances: state.instances.toLoading()));
    }
    final result = await _checklistRepository.getShiftChecklists(_shiftId);
    if (isClosed || loadId != _loadId) return;
    result.fold(
      onSuccess: (list) {
        emit(state.copyWith(instances: state.instances.toSuccess(list)));
      },
      onFailure: (error) {
        // Фоновый сбой оставляет последний известный список. Если же экран
        // ждёт загрузку, которую эта перебила, — показываем ошибку.
        final instances = state.instances;
        if (inBackground && instances.hasData && !instances.isLoading) return;
        emit(state.copyWith(instances: instances.toError(error.message)));
      },
    );
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
