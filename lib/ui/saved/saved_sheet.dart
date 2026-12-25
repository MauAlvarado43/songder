import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../state/app_controller.dart';
import '../../state/app_scope.dart';
import '../../state/saved_song.dart';
import '../theme/app_text.dart';
import '../widgets/cover_row.dart';
import '../widgets/sheet.dart';
import 'destination_sheet.dart';

/// Songs liked in this session and where they go.
Future<void> showSaved(BuildContext context) => showAppSheet(context, (context) {
  final c = AppScope.of(context);
  return [
    SliverToBoxAdapter(
      child: Row(
        children: [
          Expanded(
            child: Text(
              c.connected ? c.destinationName : 'Te gustaron',
              style: AppText.heading,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (c.connected) TextButton(onPressed: () => showDestinations(context), child: const Text('Cambiar')),
        ],
      ),
    ),
    const SliverToBoxAdapter(child: SizedBox(height: 8)),
    if (c.saved.isEmpty) const SliverToBoxAdapter(child: Text('Todavía nada por aquí.', style: AppText.meta)),
    SliverList.builder(itemCount: c.saved.length, itemBuilder: (_, i) => _row(c, c.saved[i])),
  ];
});

Widget _row(AppController c, SavedSong s) => CoverRow(
  key: ObjectKey(s),
  cover: s.song.cover,
  title: s.song.title,
  subtitle: s.song.artistLine,
  onTap: () => launchUrl(s.song.url, mode: LaunchMode.externalApplication),
  trailing: s.status == SaveStatus.failed
      ? TextButton(onPressed: () => c.retrySave(s), child: const Text('Reintentar'))
      : IconButton(onPressed: () => c.removeSaved(s), tooltip: 'Quitar', icon: const Icon(Icons.close_rounded)),
);
