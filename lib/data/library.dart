import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'playlist.dart';
import 'song.dart';
import 'spotify/load_each.dart';
import 'spotify/spotify_api.dart';
import 'spotify/spotify_exception.dart';

/// The music the user already has: liked songs, their playlists and what they
/// play the most. Used to keep it out of the recommendations.
///
/// Songs are stored as fingerprints (see [Song.fingerprintOf]), so another
/// release of a song still counts as the same one. Kept in a file of its own, as
/// it can take megabytes; later launches only download what changed.
class Library {
  Library(this._file) {
    try {
      final json = jsonDecode(_file.readAsStringSync()) as Map;
      _liked = (json['liked'] as List?)?.cast<String>();
      for (final MapEntry(:key, :value) in (json['lists'] as Map).entries) {
        _lists[key] = (snapshot: value[0], songs: (value[1] as List).cast<String>());
      }
    } on Exception {
      // Missing or damaged: it is downloaded again.
    }
    _index();
  }

  static const _pageSize = 50;
  static const _maxLiked = 20000;

  final File _file;

  /// Newest first, one entry per liked song. Null until the first full download.
  List<String>? _liked;
  final _lists = <String, ({String snapshot, List<String> songs})>{};
  List<String> _top = [];

  Set<String> _songs = {};
  Set<String> _artists = {};
  Future<void>? _sync;

  /// Pages of liked songs from an attempt that did not finish, by offset, so the
  /// next one continues from there.
  final _pages = <int, List<String>>{};
  int _pagesTotal = -1;

  /// Songs read so far by the first download; 0 when there is none going on.
  final progress = ValueNotifier(0);

  /// Every liked song. Like [playlist], only good for comparing: no id, no cover, plain text.
  List<Song> get likedSongs => _asSongs(_liked ?? const []);

  /// The user's own playlist [id], whole. Null for anyone else's.
  List<Song>? playlist(String id) => switch (_lists[id]) {
    final list? => _asSongs(list.songs),
    null => null,
  };

  static List<Song> _asSongs(List<String> fingerprints) => [
    for (final f in fingerprints)
      if (f.split(Song.separator) case [final title, ...final artists] when artists.isNotEmpty)
        Song(id: '', title: title, artists: artists, cover: ''),
  ];

  bool has(Song song) => song.keys.any(_songs.contains);

  bool knowsArtist(String name) => _artists.contains(Song.normalizeArtist(name));

  /// Completes when the library is up to date. Downloads once per launch, or
  /// again if the last attempt failed. [playlists] are the user's own.
  Future<void> ready(SpotifyApi api, List<Playlist> playlists) => _sync ??= _update(api, playlists);

  Future<void> _update(SpotifyApi api, List<Playlist> playlists) async {
    final hadCopy = _liked != null;
    final epoch = _epoch;
    void count(int songs) => hadCopy ? null : progress.value += songs;
    try {
      await _updateLists(api, playlists, count);
      _top = [
        for (final songs in await loadEach(['short_term', 'medium_term', 'long_term'], api.topSongs))
          ...songs.map((s) => s.fingerprint),
      ];
      await _updateLiked(api, count);
    } on SpotifyException catch (e) {
      _sync = null;
      // An older copy still filters well. Without one, known songs would slip in.
      if (e is SessionExpired || !hadCopy) rethrow;
    } finally {
      progress.value = 0;
      if (epoch == _epoch) {
        _index();
        await _save();
      }
    }
  }

  Future<void> _updateLists(SpotifyApi api, List<Playlist> playlists, void Function(int) count) async {
    final ids = {for (final p in playlists) p.id};
    _lists.removeWhere((id, _) => !ids.contains(id));
    final changed = [
      for (final p in playlists)
        if (p.snapshot.isEmpty || _lists[p.id]?.snapshot != p.snapshot) p,
    ];
    await loadEach(changed, (p) async {
      _lists[p.id] = (snapshot: p.snapshot, songs: await api.playlistFingerprints(p.id, onPage: count));
    });
  }

  Future<void> _updateLiked(SpotifyApi api, void Function(int) count) async {
    final first = await api.likedPage(0, _pageSize);
    final merged = _merge(first.songs, first.total);
    if (merged != null) {
      _liked = merged;
      return;
    }
    if (_pagesTotal != first.total || !listEquals(_pages[0], first.songs)) _pages.clear();
    _pagesTotal = first.total;
    _pages[0] = first.songs;
    final offsets = [for (var o = 0; o < min(first.total, _maxLiked); o += _pageSize) o];
    await loadEach(offsets.where((o) => !_pages.containsKey(o)).toList(), (o) async {
      final page = await api.likedPage(o, _pageSize);
      _pages[o] = page.songs;
      count(page.songs.length);
    });
    if (!offsets.every(_pages.containsKey)) {
      throw const SpotifyException('Spotify no entregó todos tus me gusta. Intenta de nuevo.', status: 500);
    }
    _liked = [for (final o in offsets) ..._pages[o]!];
    _pages.clear();
  }

  /// Adds the new songs of the first page to the saved copy. Null when that does
  /// not add up to [total] (songs were removed, or too many are new).
  List<String>? _merge(List<String> page, int total) {
    final old = _liked;
    if (old == null) return null;
    if (total == 0) return [];
    for (var added = 0; added < page.length; added++) {
      final overlap = min(page.length - added, old.length);
      final matches = [for (var i = 0; i < overlap; i++) page[added + i] == old[i]].every((same) => same);
      if (matches && overlap > 0 && (added + old.length == total || old.length >= _maxLiked)) {
        return [...page.take(added), ...old];
      }
    }
    return null;
  }

  void _index() {
    final all = [...?_liked, for (final l in _lists.values) ...l.songs, ..._top].where((f) => f.isNotEmpty);
    _songs = {for (final f in all) ...Song.keysOf(f)};
    _artists = {for (final f in all) ...f.split(Song.separator).skip(1)};
  }

  Future<void> _save() async {
    final text = jsonEncode({
      'liked': _liked,
      'lists': {
        for (final MapEntry(:key, :value) in _lists.entries) key: [value.snapshot, value.songs],
      },
    });
    // Written aside and renamed, so closing the app halfway cannot damage it.
    final draft = File('${_file.path}.new');
    await draft.writeAsString(text);
    await draft.rename(_file.path);
  }

  /// Checks for changes again on the next [ready].
  void refresh() => _sync = null;

  /// Grows on [clear], so a download still going on does not bring the data back.
  int _epoch = 0;

  Future<void> clear() async {
    _epoch++;
    _pages.clear();
    _liked = null;
    _lists.clear();
    _top = [];
    _sync = null;
    _index();
    if (_file.existsSync()) await _file.delete();
  }
}
