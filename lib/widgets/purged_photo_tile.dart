import 'package:flutter/material.dart';
import 'package:smenka_mobile/core/theme/colors/app_colors.dart.dart';
import 'package:smenka_mobile/l10n/localization_extension.dart';

/// Заглушка на месте фото, удалённого из хранилища по сроку хранения
/// (`checklist_photo_retention`): иконка + короткая подпись «Удалено».
///
/// Общий виджет — им пользуется и `StorageImage` (410 `FILE_PURGED` при
/// перезапросе ссылки), и потребители чек-листов (миниатюра пункта,
/// полноэкранный просмотр), поэтому цвета/размер иконки настраиваются под
/// контекст показа, а не хардкодятся под один экран.
class PurgedPhotoTile extends StatelessWidget {
  const PurgedPhotoTile({
    this.borderRadius,
    this.iconSize = 28,
    this.iconColor,
    this.textColor,
    this.backgroundColor,
    super.key,
  });

  final BorderRadius? borderRadius;
  final double iconSize;
  final Color? iconColor;
  final Color? textColor;

  /// `null` — без заливки (напр. полноэкранный просмотр на чёрном фоне).
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final icon = iconColor ?? appColors.secondary;
    final text = textColor ?? appColors.secondary;

    final content = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.no_photography_outlined, size: iconSize, color: icon),
          const SizedBox(height: 4),
          Text(
            context.l10n.checklistPhotoPurgedLabel,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: text),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    final background = backgroundColor;
    final decorated = background == null
        ? content
        : ColoredBox(color: background, child: content);

    final radius = borderRadius;
    if (radius == null) return decorated;
    return ClipRRect(borderRadius: radius, child: decorated);
  }
}
