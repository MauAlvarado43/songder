import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/system_bars.dart';
import '../../core/cover_color.dart';
import '../../state/app_controller.dart';
import '../../state/app_scope.dart';
import '../theme/app_colors.dart';
import 'card_stack.dart';
import 'empty_deck.dart';
import 'song_player.dart';
import 'swipe_buttons.dart';
import 'top_bar.dart';

/// The main screen. Its background takes the color of the current cover.
class DeckScreen extends StatefulWidget {
  const DeckScreen({super.key});

  @override
  State<DeckScreen> createState() => _DeckScreenState();
}

class _DeckScreenState extends State<DeckScreen> {
  final _stack = GlobalKey<CardStackState>();
  final _pull = ValueNotifier(0.0);
  late final AppController _c = AppScope.read(context);
  late final StreamSubscription<String> _notices;
  Color _ground = AppColors.ground;
  String? _painted;

  @override
  void initState() {
    super.initState();
    _notices = _c.notices.listen(_showNotice);
    _c.addListener(_onDeck);
    _onDeck();
  }

  void _showNotice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _onDeck() async {
    final cover = _c.deck.firstOrNull?.cover;
    if (cover == null || cover == _painted) return;
    _painted = cover;
    final color = await coverColor(cover);
    if (mounted && color != null && _painted == cover) setState(() => _ground = color);
  }

  @override
  void dispose() {
    _c.removeListener(_onDeck);
    _notices.cancel();
    _pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final empty = c.deck.isEmpty;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBars,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          color: _ground,
          child: SafeArea(
            minimum: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  const TopBar(),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Stack(
                      clipBehavior: Clip.none,
                      fit: StackFit.expand,
                      children: [
                        if (empty) const EmptyDeck(),
                        CardStack(key: _stack, songs: c.deck, pull: _pull, onSwipe: c.swipe),
                      ],
                    ),
                  ),
                  SongPlayer(song: c.deck.firstOrNull, autoplay: c.autoplay),
                  const SizedBox(height: 18),
                  SwipeButtons(
                    pull: _pull,
                    onPass: empty ? null : () => _stack.currentState!.fling(like: false),
                    onUndo: c.history.isEmpty ? null : c.undo,
                    onLike: empty ? null : () => _stack.currentState!.fling(like: true),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
