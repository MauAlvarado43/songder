import 'package:flutter/material.dart';

import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// What takes the cards' place: searching, an error, or nothing left.
class EmptyDeck extends StatelessWidget {
  const EmptyDeck({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final heading = AppText.heading.copyWith(color: Colors.white);
    final busy = c.deckError == null && (c.loading || c.session == Session.connecting);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 18,
        children: busy
            ? [
                const CircularProgressIndicator(color: AppColors.sun, strokeWidth: 5),
                ValueListenableBuilder(
                  valueListenable: c.prefs.library.progress,
                  builder: (_, songs, _) => Text(
                    songs > 0
                        ? 'Leyendo tu biblioteca: $songs canciones'
                        : c.loading
                        ? 'Buscando canciones'
                        : 'Conectando',
                    style: heading,
                    textAlign: TextAlign.center,
                  ),
                ),
              ]
            : [
                Text(c.deckError ?? 'Se acabaron las canciones', style: heading, textAlign: TextAlign.center),
                FilledButton(
                  onPressed: c.retry,
                  child: Text(
                    c.deckError != null
                        ? 'Reintentar'
                        : c.connected
                        ? 'Buscar más'
                        : 'Empezar otra vez',
                  ),
                ),
              ],
      ),
    );
  }
}
