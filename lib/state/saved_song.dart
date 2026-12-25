import '../data/song.dart';

enum SaveStatus { saving, saved, failed }

/// A liked song and how its save to Spotify is going.
class SavedSong {
  SavedSong(this.song, this.destination);

  final Song song;

  /// Playlist id, or null for the user's liked songs.
  final String? destination;
  SaveStatus status = SaveStatus.saving;

  /// Completes when the current save attempt ends, whatever the outcome.
  Future<void> attempt = Future.value();
}
