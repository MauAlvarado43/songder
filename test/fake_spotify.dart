import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songder/data/preferences.dart';
import 'package:songder/data/spotify/spotify_api.dart';
import 'package:songder/data/spotify/spotify_auth.dart';
import 'package:songder/state/app_controller.dart';

/// In-memory Spotify: canned responses plus a log of every call.
class FakeSpotify {
  final calls = <String>[];
  final opened = <Uri>[];
  final liked = <String>{};

  /// Liked songs, newest first, as [track] numbers.
  List<int> likedSongs = [];

  /// Contents of the user's own playlist and its snapshot.
  List<int> mine = [1, 2, 3, 40];

  /// Fails every page of liked songs from this offset on.
  int? breakLikedAt;
  String snapshot = 's1';

  /// Different release of a track: same song, other id.
  static Map<String, Object?> reissue(int n) => {...track(n), 'id': 'live$n', 'name': 'Song $n - Remastered 2011'};

  bool failSaves = false;
  bool refreshRevoked = false;
  int rejectNext = 0;
  int throttleNext = 0;

  Iterable<String> get writes => calls.where((c) => !c.startsWith('GET') && !c.contains('/api/token'));

  static Map<String, Object?> track(int n) => {
    'id': 't$n',
    'type': 'track',
    'name': 'Song $n',
    'artists': [
      {'name': 'Artist ${n % 30}'},
    ],
    'album': {
      'images': [
        {'url': 'https://img.test/$n'},
      ],
    },
  };

  static Map<String, Object?> _playlist(String id, String owner) => {
    'id': id,
    'name': 'List $id',
    'images': null,
    'owner': {'id': owner},
  };

  static Map<String, Object?> _items(Iterable<int> ns) => {
    'items': [
      for (final n in ns) {'item': track(n)},
      {'item': null},
    ],
    'next': null,
  };

  late final client = MockClient((r) async {
    calls.add(
      '${r.method} ${Uri.decodeComponent(r.url.path)}${r.url.hasQuery ? '?${Uri.decodeQueryComponent(r.url.query)}' : ''}${r.body.isEmpty ? '' : ' ${r.body}'}',
    );
    if (r.url.path == '/api/token') {
      if (refreshRevoked) return _json({'error': 'invalid_grant'}, 400);
      return _json({'access_token': 'new', 'refresh_token': 'r2', 'expires_in': 3600});
    }
    if (rejectNext-- > 0) return _error(401);
    if (throttleNext-- > 0) return _error(429);
    final path = r.url.path.replaceFirst('/v1', '');
    final write = r.method != 'GET';
    if (write && failSaves) return _error(403);
    switch (path) {
      case '/me':
        return _json({'id': 'me'});
      case '/me/playlists':
        if (write) return _json({..._playlist('new', 'me'), 'name': jsonDecode(r.body)['name']}, 201);
        return _json({
          'items': [
            {..._playlist('mine', 'me'), 'snapshot_id': snapshot},
            _playlist('other', 'someone'),
          ],
          'next': null,
        });
      case '/me/top/tracks':
        return _json({
          'items': [for (var n = 1; n < 7; n++) track(n)],
        });
      case '/me/tracks':
        final from = int.parse(r.url.queryParameters['offset']!), size = int.parse(r.url.queryParameters['limit']!);
        if (from >= (breakLikedAt ?? from + 1)) return _error(429);
        return _json({
          'items': [
            for (final n in likedSongs.skip(from).take(size)) {'track': reissue(n)},
          ],
          'total': likedSongs.length,
        });
      case '/me/library/contains':
        return _json([for (final u in r.url.queryParameters['uris']!.split(',')) liked.contains(u)]);
      case '/me/library':
        return http.Response('', 200);
      case '/search':
        if (r.url.queryParameters['type'] == 'track') {
          return _json({
            'tracks': {'items': []},
          });
        }
        final q = r.url.queryParameters['q']!;
        return _json({
          'playlists': {
            'items': [null, _playlist('editorial', 'spotify'), for (var i = 0; i < 3; i++) _playlist('$q $i', 'u$i')],
          },
        });
      case '/playlists/mine/items' when !write:
        final from = int.parse(r.url.queryParameters['offset']!), size = int.parse(r.url.queryParameters['limit']!);
        return _json({..._items(mine.skip(from).take(size)), 'next': from + size < mine.length ? 'more' : null});
      case final p when p.endsWith(' 0/items'):
        return _error(404);
      case final p when p.endsWith('/items'):
        return _json(write ? {'snapshot_id': 's'} : _items([for (var n = 1; n <= 60; n++) n]), write ? 201 : 200);
    }
    return _error(404);
  });

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  static http.Response _error(int status) => http.Response(
    jsonEncode({
      'error': {'status': status, 'message': 'Forbidden'},
    }),
    status,
    headers: {'retry-after': '0'},
  );

  Future<AppController> controller({bool signedIn = true, Map<String, Object> prefs = const {}}) async {
    FlutterSecureStorage.setMockInitialValues({
      if (signedIn) 'spotify.tokens': jsonEncode({'access': 'old', 'refresh': 'r1', 'expires': 0}),
    });
    SharedPreferences.setMockInitialValues(prefs);
    final auth = SpotifyAuth(client);
    return AppController(
      auth: auth,
      api: SpotifyApi(client, auth),
      prefs: await Preferences.load(folder: Directory.systemTemp.createTempSync('songder_test')),
      openUrl: (u) async {
        opened.add(u);
        return true;
      },
    );
  }
}
