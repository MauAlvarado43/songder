import '../data/song_source.dart';
import '../data/spotify/spotify_config.dart';
import 'app_state.dart';
import 'deck.dart';
import 'saved_songs.dart';

/// Signing in and out, and what depends on the user's account.
mixin Account on AppStateBase, SavedSongs, Deck {
  /// Called once at launch. [link] is the URL that opened the app, if any.
  Future<void> begin([Uri? link]) async {
    await auth.restore();
    if (link != null && await handleLink(link)) return;
    if (auth.signedIn) return loadAccount();
    return chooseSource(SongSource.demos.first);
  }

  Future<void> connect() async {
    if (!await openUrl(await auth.start())) notify('No se pudo abrir el navegador.');
  }

  /// Finishes the sign-in when [link] is the Spotify redirect. False for any other link.
  Future<bool> handleLink(Uri link) async {
    if (!link.toString().startsWith(SpotifyConfig.redirectUri)) return false;
    final before = session;
    session = Session.connecting;
    notifyListeners();
    try {
      await auth.finish(link);
    } catch (e) {
      session = before;
      notify(describe(e));
      if (auth.signedIn && before != Session.connected) {
        await loadAccount();
      } else if (deck.isEmpty && !auth.signedIn) {
        await chooseSource(SongSource.demos.first);
      }
      notifyListeners();
      return true;
    }
    await loadAccount();
    return true;
  }

  Future<void> loadAccount() async {
    session = Session.connecting;
    clearDeck();
    prefs.library.refresh();
    notifyListeners();
    try {
      userId = await api.userId();
      playlists = await api.myPlaylists();
    } catch (e) {
      deckError = describe(e);
      notifyListeners();
      return;
    }
    session = Session.connected;
    destination = playlists.any((p) => p.id == prefs.destination && p.editableBy(userId)) ? prefs.destination : null;
    await chooseSource(prefs.source ?? SongSource.topSongs);
  }

  /// The button on the empty deck: retries whatever failed.
  Future<void> retry() => session == Session.connecting ? loadAccount() : chooseSource(source);

  void setDestination(String? playlistId) {
    destination = prefs.destination = playlistId;
    notifyListeners();
  }

  Future<void> createDestination(String name) async {
    try {
      final p = await api.createPlaylist(name);
      playlists = [p, ...playlists];
      setDestination(p.id);
    } catch (e) {
      notify('No se creó la playlist. ${describe(e)}');
    }
  }

  String get destinationName => playlists.where((p) => p.id == destination).firstOrNull?.name ?? 'Tus me gusta';

  @override
  Future<void> signOut() async {
    if (session == Session.demo) return;
    session = Session.demo;
    clearDeck();
    playlists = [];
    prefs
      ..source = null
      ..destination = null;
    destination = null;
    await prefs.library.clear();
    await auth.signOut();
    await chooseSource(SongSource.demos.first);
  }
}
