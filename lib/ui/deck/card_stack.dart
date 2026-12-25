import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/song.dart';
import 'song_card.dart';

/// The top three cards. The first one follows the finger; [CardStackState.fling]
/// throws it from code (the buttons).
class CardStack extends StatefulWidget {
  const CardStack({super.key, required this.songs, required this.pull, required this.onSwipe});

  final List<Song> songs;

  /// How close the drag is to a decision: -1 pass, 0 resting, 1 like.
  final ValueNotifier<double> pull;
  final void Function({required bool like}) onSwipe;

  @override
  State<CardStack> createState() => CardStackState();
}

/// A card on its way out. The deck has already moved on.
typedef _Leaving = ({Song song, Offset from, bool like, AnimationController motion});

class CardStackState extends State<CardStack> with TickerProviderStateMixin {
  static const _decideAt = 110.0;

  final _drag = ValueNotifier(Offset.zero);
  final _leaving = <_Leaving>[];
  late final _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  Offset _settleFrom = Offset.zero;

  @override
  void initState() {
    super.initState();
    _settle.addListener(() => _move(_settleFrom * (1 - Curves.easeOutCubic.transform(_settle.value))));
  }

  void _move(Offset o) {
    final before = widget.pull.value.abs();
    _drag.value = o;
    widget.pull.value = (o.dx / _decideAt).clamp(-1.0, 1.0);
    if (before < 1 && widget.pull.value.abs() == 1) HapticFeedback.selectionClick();
  }

  void _onEnd(DragEndDetails d) {
    final dx = _drag.value.dx, vx = d.velocity.pixelsPerSecond.dx;
    final flicked = vx.abs() > 550 && dx.abs() > 30 && vx.sign == dx.sign;
    if (dx.abs() > _decideAt || flicked) return fling(like: dx > 0);
    _release();
  }

  void _release() {
    _settleFrom = _drag.value;
    _settle.forward(from: 0);
  }

  void fling({required bool like}) {
    if (widget.songs.isEmpty) return;
    final still = MediaQuery.disableAnimationsOf(context);
    final motion = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: still ? 1 : 320),
    );
    final card = (song: widget.songs.first, from: _drag.value, like: like, motion: motion);
    _settle.stop();
    _drag.value = Offset.zero;
    widget.pull.value = 0;
    setState(() => _leaving.add(card));
    motion.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _leaving.remove(card));
      motion.dispose();
    });
    widget.onSwipe(like: like);
  }

  @override
  void dispose() {
    for (final l in _leaving) {
      l.motion.dispose();
    }
    _settle.dispose();
    _drag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = SongCard.widthFor(context, box.biggest);
        final top = widget.songs.take(3).toList();
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            for (final (i, song) in top.indexed.toList().reversed)
              _Depth(
                key: ValueKey(song.id),
                depth: i,
                child: i == 0
                    ? _draggable(SongCard(song, width: width))
                    : ExcludeSemantics(child: SongCard(song, width: width)),
              ),
            for (final l in _leaving)
              IgnorePointer(
                key: ObjectKey(l.motion),
                child: AnimatedBuilder(
                  animation: l.motion,
                  child: SongCard(l.song, width: width),
                  builder: (_, card) {
                    final t = Curves.easeIn.transform(l.motion.value);
                    final exit = Offset((l.like ? 1 : -1) * (box.maxWidth + 160), l.from.dy + 40);
                    return _tilted(Offset.lerp(l.from, exit, t)!, card!);
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _draggable(Widget card) => GestureDetector(
    onPanStart: (_) => _settle.stop(),
    onPanUpdate: (d) => _move(_drag.value + Offset(d.delta.dx, d.delta.dy * .35)),
    onPanEnd: _onEnd,
    onPanCancel: _release,
    child: ValueListenableBuilder(valueListenable: _drag, child: card, builder: (_, o, card) => _tilted(o, card!)),
  );

  static Widget _tilted(Offset o, Widget card) => Transform.translate(
    offset: o,
    child: Transform.rotate(angle: o.dx / 1300, child: card),
  );
}

/// Shrinks and lowers the cards behind, easing when they move up.
class _Depth extends StatelessWidget {
  const _Depth({super.key, required this.depth, required this.child});

  final int depth;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: depth.toDouble()),
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (_, d, child) => Transform.translate(
      offset: Offset(0, 13 * d),
      child: Transform.scale(scale: 1 - .05 * d, alignment: Alignment.bottomCenter, child: child),
    ),
  );
}
