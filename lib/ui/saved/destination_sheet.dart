import 'package:flutter/material.dart';

import '../../state/app_scope.dart';
import '../theme/app_text.dart';
import '../widgets/cover_row.dart';
import '../widgets/sheet.dart';

/// Picks the playlist that receives liked songs, or creates one.
Future<void> showDestinations(BuildContext context) => showAppSheet(context, (context) {
  final c = AppScope.of(context);
  final mine = [
    for (final p in c.playlists)
      if (p.editableBy(c.userId)) p,
  ];
  void choose(String? id) {
    Navigator.pop(context);
    c.setDestination(id);
  }

  return [
    SliverToBoxAdapter(
      child: Row(
        children: [
          const Expanded(child: Text('Guardar en', style: AppText.heading)),
          TextButton(
            onPressed: () async {
              final name = await _askName(context);
              if (name == null || !context.mounted) return;
              Navigator.pop(context);
              c.createDestination(name);
            },
            child: const Text('Nueva playlist'),
          ),
        ],
      ),
    ),
    SliverToBoxAdapter(
      child: InkWell(
        onTap: () => choose(null),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text('Tus me gusta', style: c.destination == null ? AppText.itemStrong : AppText.item),
        ),
      ),
    ),
    SliverList.builder(
      itemCount: mine.length,
      itemBuilder: (_, i) => CoverRow(
        cover: mine[i].cover,
        title: mine[i].name,
        strong: mine[i].id == c.destination,
        onTap: () => choose(mine[i].id),
      ),
    ),
  ];
});

Future<String?> _askName(BuildContext context) async {
  var name = 'Songder';
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Nueva playlist', style: AppText.heading),
      content: TextFormField(
        initialValue: name,
        autofocus: true,
        style: AppText.item,
        decoration: const InputDecoration(hintText: 'Nombre'),
        onChanged: (v) => name = v,
        onFieldSubmitted: (_) => Navigator.pop(context, true),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Crear')),
      ],
    ),
  );
  return ok == true && name.trim().isNotEmpty ? name.trim() : null;
}
