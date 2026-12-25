import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'library.dart';
import 'song.dart';
import 'song_source.dart';

/// Small on-device settings. Tokens live in `SpotifyAuth`, not here.
class Preferences {
  Preferences(this._prefs, this.library) : _seen = _readSeen(_prefs);

  /// [folder] is where the library file goes; the app's private folder by default.
  static Future<Preferences> load({Directory? folder}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('library'); // up to 0.1.2 it lived here, cut short
    folder ??= await getApplicationSupportDirectory();
    return Preferences(prefs, Library(File('${folder.path}/library.json')));
  }

  static const _maxSeen = 10000;
  final SharedPreferences _prefs;
  final Set<String> _seen;
  final Library library;

  /// Up to 0.1.2, keys kept accents and punctuation (and 0.1.0 stored ids).
  static Set<String> _readSeen(SharedPreferences prefs) => {
    for (final old in prefs.getStringList('seen') ?? const <String>[])
      switch (old.split(Song.separator)) {
        [final title, final artist] => '${Song.normalizeTitle(title)}${Song.separator}${Song.normalizeArtist(artist)}',
        _ => old,
      },
    ...?prefs.getStringList('swiped'),
  };

  /// Songs already swiped do not come back, in any release.
  bool hasSeen(Song s) => _seen.contains(s.id) || s.keys.any(_seen.contains);

  void markSeen(Song s) {
    _seen.addAll(s.keys);
    while (_seen.length > _maxSeen) {
      _seen.remove(_seen.first);
    }
    _writeSeen();
  }

  void unmarkSeen(Song s) {
    _seen.removeAll([...s.keys, s.id]);
    _writeSeen();
  }

  void _writeSeen() {
    _prefs.setStringList('swiped', [..._seen]);
    _prefs.remove('seen');
  }

  SongSource? get source => SongSource.decode(_prefs.getStringList('source'));
  set source(SongSource? s) => s == null ? _prefs.remove('source') : _prefs.setStringList('source', s.encode());

  /// Playlist that receives liked songs; null means the user's liked songs.
  String? get destination => _prefs.getString('destination');
  set destination(String? id) => id == null ? _prefs.remove('destination') : _prefs.setString('destination', id);
}
