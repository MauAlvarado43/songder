import '../data/song.dart';
import 'app_state.dart';
import 'saved_song.dart';

/// Saving liked songs to Spotify and taking them back.
mixin SavedSongs on AppStateBase {
  SavedSong saveSong(Song song) {
    final s = SavedSong(song, destination);
    saved = [s, ...saved.where((x) => x.song.id != song.id)];
    retrySave(s);
    return s;
  }

  void retrySave(SavedSong s) {
    s.status = SaveStatus.saving;
    s.attempt = _save(s);
    notifyListeners();
  }

  Future<void> _save(SavedSong s) async {
    try {
      if (connected) await api.save(s.song, s.destination);
      s.status = SaveStatus.saved;
    } catch (e) {
      s.status = SaveStatus.failed;
      notify('No se guardó «${s.song.title}». ${describe(e)}');
    }
    notifyListeners();
  }

  Future<void> removeSaved(SavedSong s) async {
    if (!saved.contains(s)) return;
    saved = [...saved]..remove(s);
    notifyListeners();
    await s.attempt; // still saving: wait, or the save would land after the removal
    if (!connected || s.status != SaveStatus.saved) return;
    try {
      await api.unsave(s.song, s.destination);
    } catch (e) {
      final message = describe(e);
      if (connected) saved = [s, ...saved];
      notify('No se quitó «${s.song.title}». $message');
      notifyListeners();
    }
  }
}
