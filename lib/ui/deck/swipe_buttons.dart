import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Pass, undo and like. Pass and like grow while the card is dragged their way.
class SwipeButtons extends StatelessWidget {
  const SwipeButtons({super.key, required this.pull, required this.onPass, required this.onUndo, required this.onLike});

  final ValueNotifier<double> pull;
  final VoidCallback? onPass;
  final VoidCallback? onUndo;
  final VoidCallback? onLike;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: pull,
    builder: (_, p, _) => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 24,
      children: [
        _button(Icons.close_rounded, 'Pasar', onPass, size: 70, color: Colors.white, grow: -p),
        _button(Icons.undo_rounded, 'Deshacer', onUndo, size: 50, color: AppColors.glass, icon: Colors.white),
        _button(Icons.favorite_rounded, 'Guardar', onLike, size: 70, color: AppColors.sun, grow: p),
      ],
    ),
  );

  Widget _button(
    IconData glyph,
    String label,
    VoidCallback? onTap, {
    required double size,
    required Color color,
    Color icon = AppColors.ink,
    double grow = 0,
  }) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Opacity(
        opacity: onTap == null ? .4 : 1,
        child: Transform.scale(
          scale: 1 + grow.clamp(0.0, 1.0) * .2,
          child: Material(
            color: color,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox.square(
                dimension: size,
                child: Icon(glyph, size: size * .48, color: icon),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
