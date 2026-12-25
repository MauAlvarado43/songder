import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Rounded text button for the top bar and the source chips.
class PillButton extends StatelessWidget {
  const PillButton(
    this.label, {
    super.key,
    required this.onTap,
    this.background = AppColors.glass,
    this.foreground = Colors.white,
    this.strong = false,
    this.semanticLabel,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;
  final bool strong;
  final String? semanticLabel;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (icon != null) Icon(icon, size: 18, color: foreground),
                Flexible(
                  child: Text(
                    label,
                    semanticsLabel: semanticLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (strong ? AppText.itemStrong : AppText.item).copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
