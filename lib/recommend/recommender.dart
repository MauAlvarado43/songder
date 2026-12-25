import 'dart:math';

import '../data/library.dart';
import '../data/playlist.dart';
import '../data/song.dart';
import '../data/song_source.dart';
import '../data/spotify/load_each.dart';
import '../data/spotify/spotify_api.dart';
import '../data/spotify/spotify_exception.dart';
import 'affinity.dart';

/// Finds songs near a source.
///
/// Spotify closed its recommendations to personal apps, so this searches public
/// playlists for the source's artists and ranks the songs they share. [Affinity]
/// keeps out what only shows up in mixed lists. Songs the user already has are
/// left out too, and artists new to them go first.
class Recommender {
  Recommender(this._api, {required this.userId, Random? random}) : _random = random ?? Random();

  final SpotifyApi _api;
  final String userId;
  final Random _random;

  static const _batchSize = 40; // the "already liked" check takes 40 at most
  static const _maxPerArtist = 2;
  static const _listsPerQuery = 3;

  /// How much a song keeps of its score when the user already listens to the artist.
  static const _knownArtist = .5;

  /// [library] may still be downloading; most sources only need it at the end. [skip]
  /// tells which other songs to leave out.
  Future<List<Song>> find(
    SongSource source, {
    required Library library,
    required Future<void> libraryReady,
    required bool Function(Song) skip,
  }) async {
    final isSearch = source.kind == SourceKind.search;
    if (source.kind case SourceKind.likedSongs || SourceKind.playlist) await libraryReady;
    final seeds = await _seeds(source, library);
    if (!isSearch && seeds.isEmpty) {
      throw const SpotifyException('Ahí no hay canciones para empezar. Prueba con otra opción.', status: 404);
    }

    final seedWeights = Affinity.fromSongs(seeds);
    // Shuffling songs, not artists, favors the artists that appear the most.
    final picks = {
      for (final s in [...seeds]..shuffle(_random))
        if (seedWeights[s.artistKeys.first] == 1) s.artistKeys.first,
    }.take(5).toList();
    final v = source.value;
    final lists = await _publicLists(switch (source.kind) {
      SourceKind.search => [v, '$v mix', '$v playlist', '$v hits'],
      // The name often says the genre. When it does not, its lists score low and drop out.
      SourceKind.playlist => [source.label, ...picks.take(4)],
      _ => picks,
    });
    final affinity = Affinity(lists, isSearch ? Affinity.fromLists(lists) : seedWeights);

    // Releases of the same song share a candidate, so it cannot come up twice.
    final pool = <_Candidate>[];
    final byKey = <String, _Candidate>{};
    _Candidate candidate(Song s) {
      final keys = s.keys;
      final known = keys.map((k) => byKey[k]).nonNulls.firstOrNull;
      final c = known ?? _Candidate(s);
      if (known == null) pool.add(c);
      for (final k in keys) {
        byKey[k] ??= c;
      }
      return c;
    }

    for (final (:songs, :coherence) in affinity.lists) {
      final near = {
        if (!isSearch)
          for (final s in songs)
            for (final a in s.artists)
              if (affinity.weights[Song.normalizeArtist(a)] == 1) a,
      };
      for (final c in {for (final s in songs.where(affinity.fits)) candidate(s)}) {
        c
          ..score += coherence
          ..near.addAll(near);
      }
    }

    await libraryReady;
    final seedKeys = {for (final s in seeds) ...s.keys};
    bool isNew(_Candidate c) => !c.song.keys.any(seedKeys.contains) && !library.has(c.song) && !skip(c.song);
    if (pool.where(isNew).length < 15) {
      // More songs by the same artists: less of a discovery, but never off genre.
      final queries = isSearch ? ['genre:"$v"', 'artist:"$v"'] : [for (final a in picks) 'artist:"$a"'];
      for (final songs in await loadEach(queries, _api.searchSongs)) {
        for (final s in songs) {
          if (isSearch || s.artistKeys.any(picks.contains)) candidate(s).score += .01;
        }
      }
    }

    final best = _rank(pool.where(isNew), library);
    if (best.isEmpty) return best;
    // Covers what the library copy may miss, such as songs liked a moment ago.
    final liked = await _api.areLiked(best);
    return [
      for (final (i, s) in best.indexed)
        if (!liked[i]) s,
    ];
  }

  Future<List<Song>> _seeds(SongSource source, Library library) => switch (source.kind) {
    SourceKind.playlist => switch (library.playlist(source.value)) {
      final own? => Future.value(own),
      null => _api.playlistSongs(source.value, max: 500),
    },
    SourceKind.likedSongs => Future.value(library.likedSongs),
    SourceKind.topSongs => _api.topSongs(),
    SourceKind.search || SourceKind.demo => Future.value(const []),
  };

  Future<List<List<Song>>> _publicLists(List<String> queries) async {
    final ids = <String>{};
    for (final found in await loadEach(queries, _api.searchPlaylists)) {
      // Spotify's own editorial playlists cannot be read through the API.
      bool usable(Playlist p) => p.ownerId != 'spotify' && p.ownerId != userId;
      ids.addAll((found.where(usable).toList()..shuffle(_random)).take(_listsPerQuery).map((p) => p.id));
    }
    return loadEach(ids.toList(), _api.playlistSongs);
  }

  List<Song> _rank(Iterable<_Candidate> candidates, Library library) {
    double novelty(_Candidate c) => c.song.artists.any(library.knowsArtist) ? _knownArtist : 1;
    // Some noise, so the same source does not always give the same order.
    final ranked = [for (final c in candidates) (c, c.score * novelty(c) * (.7 + _random.nextDouble() * .6))]
      ..sort((a, b) => b.$2.compareTo(a.$2));
    final perArtist = <String, int>{};
    final out = <Song>[];
    for (final (c, _) in ranked) {
      final artist = c.song.artists.first;
      final count = perArtist[artist] = (perArtist[artist] ?? 0) + 1;
      if (count > _maxPerArtist) continue;
      out.add(c.song.withPlayedWith(c.near.difference(c.song.artists.toSet()).take(2).toList()));
      if (out.length == _batchSize) break;
    }
    return out;
  }
}

class _Candidate {
  _Candidate(this.song);
  final Song song;
  double score = 0;
  final Set<String> near = {};
}
