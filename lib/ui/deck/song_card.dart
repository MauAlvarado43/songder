import 'package:flutter/material.dart';

import '../../data/song.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';
import '../widgets/cover.dart';

class SongCard extends StatelessWidget {
  const SongCard(this.song, {super.key, required this.width});

  final Song song;
  final double width;

  static const _padding = 12.0;
  static double _textHeight(BuildContext context) => MediaQuery.textScalerOf(context).scale(100);

  /// Widest card that fits in [box], leaving room for the cards peeking below.
  static double widthFor(BuildContext context, Size box) {
    final byHeight = box.height - _textHeight(context) - _padding - 40;
    return byHeight.clamp(120.0, box.width.clamp(120.0, 440.0));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(_padding, _padding, _padding, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Cover(song.cover, size: width - _padding * 2),
          Container(
            height: _textHeight(context),
            padding: const EdgeInsets.fromLTRB(6, 11, 6, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _line(song.title, AppText.song),
                _line(song.artistLine, AppText.artist),
                if (song.playedWith.isNotEmpty) _line('Suena junto a ${song.playedWith.join(' y ')}', AppText.meta),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(String text, TextStyle style) => Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
}
