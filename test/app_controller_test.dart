import 'package:flutter_test/flutter_test.dart';
import 'package:songder/data/song.dart';
import 'package:songder/data/song_source.dart';
import 'package:songder/state/app_controller.dart';
import 'package:songder/state/app_state.dart';
import 'package:songder/state/saved_song.dart';

import 'fake_spotify.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeSpotify spotify;
  setUp(() => spotify = FakeSpotify());

  Future<AppController> connected([Map<String, Object> prefs = const {}]) async {
    final c = await spotify.controller(prefs: prefs);
    await c.begin();
    spotify.calls.clear();
    return c;
  }

  test('demo works without Spotify', () async {
    final c = await spotify.controller(signedIn: false);
    await c.begin();
    expect(c.deck, hasLength(15));
    c.swipe(like: true);
    c.swipe(like: false);
    expect([c.saved.length, c.deck.length], [1, 13]);
    c.undo();
    c.undo();
    expect([c.saved.length, c.deck.length], [0, 15]);
    expect(spotify.calls, isEmpty);
  });

  test('sign-in: opens Spotify, checks state, loads the account', () async {
    final c = await spotify.controller(signedIn: false);
    await c.begin();
    await c.connect();
    final q = spotify.opened.single.queryParameters;
    expect(q['redirect_uri'], 'songder-login://callback');
    expect(q['code_challenge_method'], 'S256');

    await c.handleLink(Uri.parse('songder-login://callback?code=abc&state=forged'));
    expect([c.session, spotify.calls], [Session.demo, isEmpty]);

    await c.handleLink(Uri.parse('songder-login://callback?code=abc&state=${q['state']}'));
    expect(c.session, Session.connected);
    expect(spotify.calls.first, allOf(contains('code=abc'), contains('code_verifier=')));
    expect(c.deck, isNotEmpty);
  });

  test('sign-in survives Android killing the app', () async {
    final c = await spotify.controller(signedIn: false);
    await c.begin();
    await c.connect();
    final state = spotify.opened.single.queryParameters['state'];
    final reborn = AppController(auth: c.auth, api: c.api, prefs: c.prefs, openUrl: c.openUrl);
    await reborn.begin(Uri.parse('songder-login://callback?code=abc&state=$state'));
    expect(reborn.session, Session.connected);
  });

  test('canceling the sign-in stays in the demo', () async {
    final c = await spotify.controller(signedIn: false);
    await c.begin();
    await c.connect();
    final state = spotify.opened.single.queryParameters['state'];
    await c.handleLink(Uri.parse('songder-login://callback?error=access_denied&state=$state'));
    expect([c.session, c.deck.length], [Session.demo, 15]);
  });

  test('recommendations skip seeds, liked and seen songs and cap artists', () async {
    spotify.liked.add('spotify:track:t20');
    final c = await connected({
      'seen': ['t21'],
    });
    final ids = c.deck.map((s) => s.id);
    expect(ids.toSet().intersection({'t1', 't2', 't3', 't4', 't5', 't6', 't20', 't21'}), isEmpty);
    expect(ids.toSet(), hasLength(ids.length));
    expect(c.deck.first.playedWith, isNotEmpty);
  });

  test('leaves out everything the user already has, in any release', () async {
    spotify
      ..likedSongs = [for (var n = 10; n < 40; n++) n]
      ..mine = [41, 42, 43];
    final c = await connected();
    final had = {for (var n = 10; n < 40; n++) 't$n', 't41', 't42', 't43'};
    expect(c.deck.map((s) => s.id).toSet().intersection(had), isEmpty);
    expect(c.deck, isNotEmpty);
  });

  test('all the liked songs can be the source, without downloading them again', () async {
    spotify.likedSongs = [for (var n = 100; n < 220; n++) n];
    final c = await connected();
    await c.chooseSource(SongSource.likedSongs);
    expect(spotify.calls.where((x) => x.contains('/me/tracks')), isEmpty);
    expect([c.deckError, c.deck.isEmpty], [null, false]);
    expect(c.deck.first.playedWith.first, startsWith('Artist'));
  });

  test('without liked songs, that source says so', () async {
    final c = await connected();
    await c.chooseSource(SongSource.likedSongs);
    expect(c.deckError, isNotNull);
  });

  test('artists new to the user go first', () async {
    // Artists 10-19 are known through songs that are not candidates themselves.
    spotify.mine = [for (var n = 100; n < 110; n++) n];
    final c = await connected();
    final known = {for (var n = 10; n < 20; n++) 'Artist $n'};
    final half = c.deck.take(c.deck.length ~/ 2);
    expect(half.where((s) => known.contains(s.artists.first)), isEmpty);
  });

  test('later launches only download what changed', () async {
    spotify.likedSongs = [for (var n = 100; n < 230; n++) n];
    final c = await connected();
    Iterable<String> libraryCalls() =>
        spotify.calls.where((x) => x.contains('/me/tracks') || x.contains('/mine/items'));

    await c.loadAccount();
    expect(libraryCalls(), hasLength(1));

    spotify.calls.clear();
    spotify
      ..likedSongs = [50, ...spotify.likedSongs]
      ..mine = [51]
      ..snapshot = 's2';
    await c.loadAccount();
    expect(libraryCalls(), hasLength(2));
    expect(c.deck.map((s) => s.id).toSet().intersection({'t50', 't51'}), isEmpty);

    spotify.calls.clear();
    spotify.likedSongs.removeAt(60);
    await c.loadAccount();
    expect(libraryCalls(), hasLength(3), reason: 'a removal downloads the liked songs again');
  });

  test('a skipped song does not come back as another release', () async {
    final c = await connected();
    final skipped = c.deck.first;
    c.swipe(like: false);
    final other = Song.parse(FakeSpotify.reissue(int.parse(skipped.id.substring(1))))!;
    expect(c.prefs.hasSeen(other), isTrue);
  });

  test('the same song never comes up twice, even with its artists swapped', () {
    Song song(String title, List<String> artists) => Song(id: '', title: title, artists: artists, cover: '');
    expect(song('Tití (Remix)', ['A', 'B']).sameAs(song('Titi', ['b'])), isTrue);
    expect(song('Tití', ['A']).sameAs(song('Titi', ['B'])), isFalse);
  });

  test('long playlists and libraries count whole', () async {
    spotify
      ..mine = [for (var n = 1000; n < 3500; n++) n, 50]
      ..likedSongs = [for (var n = 4000; n < 10000; n++) n, 51];
    final c = await connected();
    final library = c.prefs.library;
    expect([library.playlist('mine')!.length, library.likedSongs.length], [2501, 6001]);
    expect(c.deck.map((s) => s.id).toSet().intersection({'t50', 't51'}), isEmpty);
    expect(library.progress.value, 0);
  });

  test('a download cut by the quota continues where it was', () async {
    spotify
      ..likedSongs = [for (var n = 4000; n < 5000; n++) n]
      ..breakLikedAt = 600;
    final c = await connected();
    expect([c.deckError, c.deck], [isNotNull, isEmpty]);
    spotify
      ..breakLikedAt = null
      ..calls.clear();
    await c.retry();
    expect([c.deckError, c.deck.isEmpty], [null, false]);
    expect(spotify.calls.where((x) => x.contains('/me/tracks')), hasLength(9)); // the first page, then 600 on
  });

  test('songs swiped in older versions stay out', () async {
    final c = await connected({
      'seen': ['t21', "don't say, ámame\tartist 5"],
    });
    Song song(String id, String title, String artist) => Song(id: id, title: title, artists: [artist], cover: '');
    expect(c.prefs.hasSeen(song('t21', 'X', 'Y')), isTrue);
    expect(c.prefs.hasSeen(song('z', 'Don’t say amame', 'Artist 5')), isTrue);
  });

  test('fingerprints ignore version notes only', () {
    String key(String title) => Song(id: '', title: title, artists: const ['A'], cover: '').keys.single;
    expect(key('Creep (Acoustic)'), key('Creep'));
    expect(key('Stay feat. Someone'), key('Stay'));
    expect(key('Dákiti'), key('DAKITI'));
    expect(key("Don't Stop"), key('Don’t Stop!'));
    expect(key('???'), isNot(key('!!!')));
    expect(key("(I Can't Get No) Satisfaction - Mono"), key('(I Can’t Get No) Satisfaction'));
    expect(key('(What) A'), isNot(key('(Sittin) B')));
    expect(key('Defeat'), isNot(key('De')));
  });

  test('refreshes the token once for parallel requests', () async {
    final c = await spotify.controller();
    await c.begin();
    expect(spotify.calls.where((x) => x.contains('/api/token')), hasLength(1));
  });

  test('like, undo and playlists send the right requests', () async {
    final c = await connected();
    final uri = c.deck.first.uri;
    c.swipe(like: true);
    c.undo();
    await pumpEventQueue();
    expect(spotify.writes, ['PUT /v1/me/library?uris=$uri', 'DELETE /v1/me/library?uris=$uri']);
    expect(c.deck.first.uri, uri);

    spotify.calls.clear();
    await c.createDestination('Mi lista');
    c.swipe(like: true);
    await pumpEventQueue();
    await c.removeSaved(c.saved.single);
    expect(spotify.writes, [
      'POST /v1/me/playlists {"name":"Mi lista","public":false}',
      'POST /v1/playlists/new/items {"uris":["$uri"]}',
      'DELETE /v1/playlists/new/items {"items":[{"uri":"$uri"}]}',
    ]);
    expect([c.destinationName, c.saved], ['Mi lista', isEmpty]);
  });

  test('a failed save can be retried', () async {
    final c = await connected();
    final notices = <String>[];
    c.notices.listen(notices.add);
    spotify.failSaves = true;
    c.swipe(like: true);
    await pumpEventQueue();
    expect(c.saved.single.status, SaveStatus.failed);
    expect(notices.single, contains('No se guardó'));
    spotify.failSaves = false;
    c.retrySave(c.saved.single);
    await pumpEventQueue();
    expect(c.saved.single.status, SaveStatus.saved);
  });

  test('recovers from 401 and short 429s', () async {
    final c = await connected();
    spotify
      ..rejectNext = 1
      ..throttleNext = 1;
    await c.chooseSource(const SongSource(SourceKind.playlist, 'Mine', 'mine'));
    expect([c.deckError, c.deck.isEmpty], [null, false]);
    expect(c.deck.map((s) => s.id).toSet().intersection({'t1', 't2', 't3', 't40'}), isEmpty);
  });

  test('an expired session goes back to the demo', () async {
    spotify.refreshRevoked = true;
    final c = await spotify.controller();
    await c.begin();
    await pumpEventQueue();
    expect([c.session, c.deck.length, c.auth.signedIn], [Session.demo, 15, false]);
  });

  test('swiping everything ends without looping on refills', () async {
    final c = await connected();
    for (var i = 0; i < 200 && c.deck.isNotEmpty; i++) {
      c.swipe(like: false);
      await pumpEventQueue();
    }
    expect([c.deck.isEmpty, c.loading], [true, false]);
    expect(spotify.calls.where((x) => x.contains('/me/top')).length, lessThan(5));
  });

  test('the last source chosen wins over a slower one', () async {
    final c = await connected();
    final slow = c.chooseSource(SongSource.search('jazz'));
    final fast = c.chooseSource(SongSource.search('metal'));
    await Future.wait([slow, fast]);
    expect(c.source.value, 'metal');
    expect(c.deck.map((s) => s.id).toSet(), hasLength(c.deck.length));
  });
}
