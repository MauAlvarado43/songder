import 'package:flutter/material.dart';

import '../../data/song_source.dart';
import '../../state/app_scope.dart';
import '../../version.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/cover_row.dart';
import '../widgets/pill_button.dart';
import '../widgets/sheet.dart';

/// Picks what the recommendations start from.
Future<void> showSources(BuildContext context) => showAppSheet(context, (context) {
  final c = AppScope.of(context);
  void choose(SongSource s) {
    Navigator.pop(context);
    c.chooseSource(s);
  }

  final chips = c.connected
      ? [SongSource.likedSongs, SongSource.topSongs, for (final g in SongSource.genres) SongSource.search(g)]
      : SongSource.demos;
  return [
    SliverToBoxAdapter(
      child: Text(c.connected ? 'Descubrir a partir de' : 'Canciones de ejemplo', style: AppText.heading),
    ),
    if (c.connected)
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: TextField(
            style: AppText.item,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(hintText: 'Género, artista o mood'),
            onSubmitted: (text) {
              if (text.trim().isNotEmpty) choose(SongSource.search(text.trim()));
            },
          ),
        ),
      ),
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in chips)
              PillButton(
                s.label,
                onTap: () => choose(s),
                strong: s == c.source,
                background: s == c.source ? AppColors.ink : AppColors.field,
                foreground: s == c.source ? Colors.white : AppColors.ink,
              ),
          ],
        ),
      ),
    ),
    if (c.playlists.isNotEmpty)
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 8, bottom: 6),
          child: Text('Tus playlists', style: AppText.heading),
        ),
      ),
    SliverList.builder(
      itemCount: c.playlists.length,
      itemBuilder: (_, i) {
        final p = c.playlists[i];
        final s = SongSource.playlist(p.id, p.name);
        return CoverRow(cover: p.cover, title: p.name, strong: s == c.source, onTap: () => choose(s));
      },
    ),
    if (c.connected)
      SliverToBoxAdapter(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Songder $appVersion', style: AppText.meta),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                c.signOut();
              },
              child: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
  ];
});
