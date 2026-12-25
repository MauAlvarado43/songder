import 'account.dart';
import 'app_state.dart';
import 'deck.dart';
import 'saved_songs.dart';

/// App state plus every action, split by feature into mixins.
class AppController extends AppStateBase with SavedSongs, Deck, Account {
  AppController({required super.auth, required super.api, required super.prefs, required super.openUrl});
}
