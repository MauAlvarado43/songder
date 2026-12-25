import '../data/demo_songs.dart';
import '../data/song.dart';
import '../data/song_source.dart';
import '../recommend/recommender.dart';
import 'app_state.dart';
import 'saved_songs.dart';

/// The stack of cards: choosing a source, swiping, undoing and refilling.
mixin Deck on AppStateBase, SavedSongs {
  static const _refillBelow = 6;

  /// Grows with every source change, so late results from an old one are dropped.
  int _run = 0;

  /// The source has little left; asking again on each swipe would burn quota.
  bool _dry = false;

  Future<void> chooseSource(SongSource s) async {
    source = s;
    _run++;
    _dry = false;
    loading = false;
    deckError = null;
    deck = s.kind == SourceKind.demo ? demoSongs(s) : [];
    if (s.kind != SourceKind.demo) {
      prefs.source = s;
      await _refill();
    }
    notifyListeners();
  }

  void swipe({required bool like}) {
    if (deck.isEmpty) return;
    final song = deck.first;
    deck = deck.sublist(1);
    autoplay = true;
    if (connected) prefs.markSeen(song);
    history.add((song: song, saved: like ? saveSong(song) : null));
    if (connected && deck.length < _refillBelow && !_dry) _refill();
    notifyListeners();
  }

  void undo() {
    if (history.isEmpty) return;
    final last = history.removeLast();
    if (connected) prefs.unmarkSeen(last.song);
    if (last.saved case final s?) removeSaved(s);
    deck = [last.song, ...deck];
    notifyListeners();
  }

  bool _isTaken(Song s) => prefs.hasSeen(s) || deck.any(s.sameAs) || saved.any((x) => s.sameAs(x.song));

  Future<void> _refill() async {
    if (loading) return;
    final run = _run;
    loading = true;
    deckError = null;
    notifyListeners();
    try {
      final mine = [
        for (final p in playlists)
          if (p.editableBy(userId)) p,
      ];
      final libraryReady = prefs.library.ready(api, mine)..ignore(); // awaited, and its error handled, inside find
      final found = await Recommender(
        api,
        userId: userId,
      ).find(source, library: prefs.library, libraryReady: libraryReady, skip: _isTaken);
      if (run != _run) return;
      // Cards may have been swiped, or put back, while this was loading.
      final fresh = [
        for (final s in found)
          if (!_isTaken(s)) s,
      ];
      deck = [...deck, ...fresh];
      _dry = fresh.length < 3;
    } catch (e) {
      if (run != _run) return;
      _dry = true;
      deckError = describe(e);
    }
    loading = false;
    notifyListeners();
  }

  void clearDeck() {
    _run++;
    loading = false;
    deckError = null;
    deck = [];
    saved = [];
    history.clear();
  }
}
