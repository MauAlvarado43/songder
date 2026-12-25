import 'dart:math';

import '../data/song.dart';

typedef CoherentList = ({List<Song> songs, double coherence});

/// Which public playlists, and which artists in them, fit a source.
///
/// Spotify no longer tells an artist's genre, so it is inferred from company. A
/// list is as coherent as the share of its songs by the source's artists: a
/// reggaeton list scores high for a reggaeton source, a party mix scores low.
/// Mixes are set aside, but still used as contrast: an artist more at home in
/// them than in the coherent lists does not fit.
class Affinity {
  /// [weights] says how much each source artist represents the source, from 0 to 1.
  /// Its keys are [Song.artistKeys], as every artist in this class.
  Affinity(List<List<Song>> all, this.weights) {
    double weigh(Song s) => s.artistKeys.map((a) => weights[a] ?? 0).reduce(max);
    final scored = <CoherentList>[
      for (final songs in all)
        if (songs.isNotEmpty) (songs: songs, coherence: songs.map(weigh).reduce((a, b) => a + b) / songs.length),
    ]..sort((a, b) => b.coherence.compareTo(a.coherence));
    if (scored.isEmpty || scored.first.coherence == 0) return;

    // A single artist's list is always coherent, so it cannot set the bar.
    final best = scored.where((l) => _artists(l.songs).length >= _fewArtists).firstOrNull ?? scored.first;
    final bar = best.coherence * _tolerance;
    lists = scored.where((l) => l.coherence >= bar).toList();

    final inside = _rates(lists);
    final outside = _rates(scored.skip(lists.length));
    final support = <String, int>{};
    for (final l in lists) {
      for (final a in _artists(l.songs)) {
        support[a] = (support[a] ?? 0) + 1;
      }
    }
    // One appearance may be chance; with few lists there is nothing else to go by.
    final enough = lists.length >= 3 ? 2 : 1;
    _fitting = {
      for (final MapEntry(key: a, value: n) in support.entries)
        if (n >= enough && inside[a]! >= (outside[a] ?? 0)) a,
    };
  }

  static const _tolerance = .6;
  static const _fewArtists = 8;

  final Map<String, double> weights;

  /// The coherent lists, best first.
  List<CoherentList> lists = const [];
  Set<String> _fitting = const {};

  bool fits(Song s) => s.artistKeys.any((a) => weights[a] == 1 || _fitting.contains(a));

  static Set<String> _artists(List<Song> songs) => {for (final s in songs) ...s.artistKeys};

  /// Share of the songs in [lists] that each artist takes.
  static Map<String, double> _rates(Iterable<CoherentList> lists) {
    final songs = [for (final l in lists) ...l.songs];
    final counts = <String, double>{};
    for (final s in songs) {
      for (final a in s.artistKeys) {
        counts[a] = (counts[a] ?? 0) + 1;
      }
    }
    return counts.map((a, n) => MapEntry(a, n / songs.length));
  }

  /// Weights for a source made of songs. An artist with one song in a source
  /// where others repeat may be a stray, so it counts half.
  static Map<String, double> fromSongs(List<Song> songs) {
    final counts = <String, int>{};
    for (final s in songs) {
      for (final a in s.artistKeys) {
        counts[a] = (counts[a] ?? 0) + 1;
      }
    }
    final repeats = counts.values.where((n) => n > 1).length >= 3;
    return counts.map((a, n) => MapEntry(a, n > 1 || !repeats ? 1 : .5));
  }

  /// Weights for a text search, which has no songs of its own: the artists its
  /// lists agree on.
  static Map<String, double> fromLists(List<List<Song>> lists) {
    final counts = <String, int>{};
    for (final songs in lists) {
      for (final a in _artists(songs)) {
        counts[a] = (counts[a] ?? 0) + 1;
      }
    }
    final most = counts.values.fold(0, max);
    // Half of the most repeated artist's lists is what tells a genre's names from guests.
    final core = max(2, (most / 2).ceil());
    return {
      for (final MapEntry(key: a, value: n) in counts.entries)
        if (n >= core) a: 1,
    };
  }
}
