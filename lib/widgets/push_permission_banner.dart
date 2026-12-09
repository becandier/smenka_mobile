import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smenka_mobile/core/network/api_exceptions.dart';
import 'package:smenka_mobile/core/router/app_modals.dart';
import 'package:smenka_mobile/core/theme/colors/app_colors.dart.dart';
import 'package:smenka_mobile/l10n/error_localization.dart';
import 'package:smenka_mobile/l10n/localization_extension.dart';
import 'package:smenka_mobile/shared/push/_push.dart';

/// Плашка web push на главной (`web_push`): «Включите уведомления» или, на
/// iPhone/iPad в обычной вкладке Safari, «Установите приложение на экран
/// „Домой“». Когда показывать, решает `PushState.banner`; виджет читает
/// глобальный [PushCubit] (см. `lib/shared/push/`) и своего провайдера не
/// требует. Вне web и без условий показа — пустое место.
///
/// Переход к инструкции установки передаёт экран ([onShowInstallGuide]):
/// виджет не зависит от роутера и проверяется тестом на Dart VM.
class PushPermissionBanner extends StatelessWidget {
  const PushPermissionBanner({required this.onShowInstallGuide, super.key});

  final VoidCallback onShowInstallGuide;

  @override
  Widget build(BuildContext context) {
    final banner = context.select((PushCubit cubit) => cubit.state.banner);
    final isBusy = context.select((PushCubit cubit) => cubit.state.isBusy);
    final l10n = context.l10n;

    return switch (banner) {
      PushBanner.none => const SizedBox.shrink(),
      PushBanner.enable => _BannerBody(
        icon: Icons.notifications_active_outlined,
        text: l10n.pushBannerEnableText,
        actionLabel: l10n.pushBannerEnableAction,
        // Не async-замыкание: запрос разрешения уходит синхронно внутри
        // нажатия, как того требует iOS.
        onAction: isBusy ? null : () => _enable(context),
        isLoading: isBusy,
      ),
      PushBanner.install => _BannerBody(
        icon: Icons.install_mobile_outlined,
        text: l10n.pushBannerInstallText,
        actionLabel: l10n.pushBannerInstallAction,
        onAction: onShowInstallGuide,
      ),
    };
  }

  static void _enable(BuildContext context) =>
      showPushActionError(context, context.read<PushCubit>().enable());
}

/// Сообщение по коду, если включение или выключение push
/// (`PushCubit.enable`/`disable`) вернуло ошибку. Действие запускает
/// вызывающий — синхронно внутри нажатия.
void showPushActionError(BuildContext context, Future<ApiException?> action) {
  unawaited(
    action.then((error) {
      if (error == null || !context.mounted) return;
      context.modals.showError(
        localizedErrorMessage(
          context,
          code: error.code,
          fallback: error.message,
        ),
      );
    }),
  );
}

class _BannerBody extends StatelessWidget {
  const _BannerBody({
    required this.icon,
    required this.text,
    required this.actionLabel,
    required this.onAction,
    this.isLoading = false,
  });

  final IconData icon;
  final String text;
  final String actionLabel;
  final VoidCallback? onAction;

  /// Действие идёт (включение ждёт `getToken` до минуты): индикатор вместо
  /// подписи кнопки.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colors.primary.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.only(left: 16, top: 10, right: 8, bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: textTheme.bodyMedium?.copyWith(color: colors.ink),
                  ),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                  onPressed: () => context.read<PushCubit>().snoozeBanner(),
                  child: Text(context.l10n.pushBannerLater),
                ),
                TextButton(
                  onPressed: onAction,
                  child: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(actionLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
