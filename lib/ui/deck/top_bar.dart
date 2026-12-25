import 'package:flutter/material.dart';

import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../saved/saved_sheet.dart';
import '../sources/sources_sheet.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/pill_button.dart';

class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    return Row(
      spacing: 6,
      children: [
        const Text('Songder', style: AppText.wordmark),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: PillButton(
              c.source.label,
              onTap: c.session == Session.connecting ? null : () => showSources(context),
            ),
          ),
        ),
        PillButton(
          '${c.saved.length}',
          icon: Icons.favorite_rounded,
          semanticLabel: 'Guardadas: ${c.saved.length}',
          onTap: () => showSaved(context),
        ),
        if (c.session == Session.demo)
          PillButton('Conectar', onTap: c.connect, background: AppColors.sun, foreground: AppColors.ink, strong: true),
      ],
    );
  }
}
