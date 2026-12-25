import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/playlist.dart';
import '../data/preferences.dart';
import '../data/song.dart';
import '../data/song_source.dart';
import '../data/spotify/spotify_api.dart';
import '../data/spotify/spotify_auth.dart';
import '../data/spotify/spotify_exception.dart';
import 'saved_song.dart';

enum Session { demo, connecting, connected }

/// One swipe, kept so it can be undone.
typedef Swipe = ({Song song, SavedSong? saved});

/// All the app state. Behavior lives in the mixins of `AppController`.
abstract class AppStateBase extends ChangeNotifier {
  AppStateBase({required this.auth, required this.api, required this.prefs, required this.openUrl});

  final SpotifyAuth auth;
  final SpotifyApi api;
  final Preferences prefs;
  final Future<bool> Function(Uri) openUrl;

  Session session = Session.demo;
  String userId = '';
  List<Playlist> playlists = [];
  String? destination;

  SongSource source = SongSource.demos.first;
  List<Song> deck = [];
  bool loading = false;

  /// Why the deck is empty, when something failed.
  String? deckError;
  List<SavedSong> saved = [];
  final List<Swipe> history = [];

  /// Browsers and people alike dislike sudden sound: songs start by themselves
  /// only after the first swipe.
  bool autoplay = false;

  final _notices = StreamController<String>.broadcast();

  /// One-off messages for the snack bar.
  Stream<String> get notices => _notices.stream;

  bool get connected => session == Session.connected;

  void notify(String message) => _notices.add(message);

  /// Text for a failed request; an expired session also goes back to the demo.
  String describe(Object error) {
    if (error is SessionExpired && session != Session.demo) scheduleMicrotask(signOut);
    if (error is SpotifyException) return error.message;
    debugPrint('Unexpected error: $error');
    return 'Algo falló. Intenta de nuevo.';
  }

  Future<void> signOut();

  @override
  void dispose() {
    _notices.close();
    super.dispose();
  }
}
