part of '../view/profile_page.dart';

/// «Push-уведомления на этом устройстве» (`web_push`). Состояния — из
/// `PushState.toggle`: скрыт (не web, не поддерживается, сервер выключил),
/// включён, выключен, запрещён в браузере (неактивен, с подсказкой). При
/// ошибке переключатель остаётся в прежнем положении — его не меняет
/// состояние кубита — и показывается сообщение по коду.
class _PushToggleTile extends StatelessWidget {
  const _PushToggleTile();

  @override
  Widget build(BuildContext context) {
    final toggle = context.select((PushCubit cubit) => cubit.state.toggle);
    final isBusy = context.select((PushCubit cubit) => cubit.state.isBusy);
    if (toggle == PushToggle.hidden) return const SizedBox.shrink();

    final l10n = context.l10n;
    final appColors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final isBlocked = toggle == PushToggle.blocked;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: appColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isBlocked
                        ? Icons.notifications_off_outlined
                        : Icons.notifications_outlined,
                    size: 20,
                    color: appColors.secondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.pushToggleTitle,
                      style: textTheme.bodyMedium,
                    ),
                  ),
                  // Включение ждёт getToken до минуты (свежий профиль) —
                  // показываем, что идёт работа.
                  if (isBusy)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator.adaptive(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  Switch.adaptive(
                    value: toggle == PushToggle.on,
                    // Не async-замыкание: при включении запрос разрешения
                    // уходит синхронно внутри нажатия (требование iOS).
                    onChanged: isBlocked || isBusy
                        ? null
                        : (value) => _onChanged(context, enable: value),
                  ),
                ],
              ),
              if (isBlocked)
                Padding(
                  padding: const EdgeInsets.only(left: 32, bottom: 8),
                  child: Text(
                    l10n.pushToggleBlockedHint,
                    style: textTheme.bodySmall?.copyWith(
                      color: appColors.muted,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static void _onChanged(BuildContext context, {required bool enable}) {
    final cubit = context.read<PushCubit>();
    showPushActionError(context, enable ? cubit.enable() : cubit.disable());
  }
}
