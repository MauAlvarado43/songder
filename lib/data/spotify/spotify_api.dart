import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../playlist.dart';
import '../song.dart';
import 'spotify_auth.dart';
import 'spotify_exception.dart';

/// The Web API endpoints the app uses, all open to Personal tier apps.
class SpotifyApi {
  SpotifyApi(this._http, this._auth);

  final http.Client _http;
  final SpotifyAuth _auth;

  Future<String> userId() async => (await _send('GET', '/me'))['id'];

  Future<List<Playlist>> myPlaylists({int max = 1000}) async =>
      Playlist.parseAll(await _pages('/me/playlists', pageSize: 50, max: max));

  Future<Playlist> createPlaylist(String name) async =>
      Playlist.parse(await _send('POST', '/me/playlists', body: {'name': name, 'public': false}))!;

  /// [range] is short_term (4 weeks), medium_term (6 months) or long_term (1 year).
  Future<List<Song>> topSongs([String range = 'medium_term']) async =>
      Song.parseAll((await _send('GET', '/me/top/tracks', query: {'limit': '50', 'time_range': range}))['items']);

  /// Liked songs as fingerprints, newest first.
  Future<({List<String> songs, int total})> likedPage(int offset, int limit) async {
    final page = await _send('GET', '/me/tracks', query: {'limit': '$limit', 'offset': '$offset'});
    return (songs: [for (final s in page['items']) Song.fingerprintOf(s)], total: page['total'] as int);
  }

  /// The whole playlist as fingerprints. [onPage] gets the size of each page as it arrives.
  Future<List<String>> playlistFingerprints(String id, {void Function(int)? onPage}) async => [
    for (final s in await _pages('/playlists/$id/items', pageSize: 100, max: 20000, onPage: onPage))
      Song.fingerprintOf(s),
  ];

  Future<List<Song>> playlistSongs(String id, {int max = 100}) async =>
      Song.parseAll(await _pages('/playlists/$id/items', pageSize: 100, max: max));

  // Search returns 10 results at most per request.
  Future<List<Playlist>> searchPlaylists(String text) async =>
      Playlist.parseAll((await _search(text, 'playlist'))['playlists']['items']);

  Future<List<Song>> searchSongs(String text) async => Song.parseAll((await _search(text, 'track'))['tracks']['items']);

  /// Which of [songs] (up to 40) are already in the user's liked songs.
  Future<List<bool>> areLiked(List<Song> songs) async =>
      List<bool>.from(await _send('GET', '/me/library/contains', query: {'uris': songs.map((s) => s.uri).join(',')}));

  /// Saves to [playlistId], or to the user's liked songs when null.
  Future<void> save(Song song, String? playlistId) => playlistId == null
      ? _send('PUT', '/me/library', query: {'uris': song.uri})
      : _send(
          'POST',
          '/playlists/$playlistId/items',
          body: {
            'uris': [song.uri],
          },
        );

  Future<void> unsave(Song song, String? playlistId) => playlistId == null
      ? _send('DELETE', '/me/library', query: {'uris': song.uri})
      : _send(
          'DELETE',
          '/playlists/$playlistId/items',
          body: {
            'items': [
              {'uri': song.uri},
            ],
          },
        );

  Future<dynamic> _search(String text, String type) =>
      _send('GET', '/search', query: {'q': text, 'type': type, 'limit': '10'});

  Future<List<Object?>> _pages(
    String path, {
    required int pageSize,
    required int max,
    void Function(int)? onPage,
  }) async {
    final out = <Object?>[];
    for (var offset = 0; offset < max; offset += pageSize) {
      final page = await _send('GET', path, query: {'limit': '$pageSize', 'offset': '$offset'});
      out.addAll(page['items']);
      onPage?.call((page['items'] as List).length);
      if (page['next'] == null) break;
    }
    return out;
  }

  Future<dynamic> _send(String method, String path, {Map<String, String>? query, Object? body, int retries = 2}) async {
    final request = http.Request(method, Uri.https('api.spotify.com', '/v1$path', query));
    request.headers['Authorization'] = 'Bearer ${await _auth.accessToken()}';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response r;
    try {
      r = await http.Response.fromStream(await _http.send(request)).timeout(const Duration(seconds: 20));
    } on Exception {
      throw const SpotifyException('No hay conexión con Spotify.');
    }
    final json = _tryDecode(r);
    if (r.statusCode < 300) return json;

    final error = json is Map && json['error'] is Map ? json['error'] as Map : const {};
    Future<dynamic> again() => _send(method, path, query: query, body: body, retries: retries - 1);
    if (r.statusCode == 401 && retries > 0) {
      _auth.invalidateAccess();
      return again();
    }
    if (r.statusCode == 429) {
      final wait = int.tryParse(r.headers['retry-after'] ?? '') ?? 2;
      if (retries > 0 && wait <= 10 && error['reason'] != 'QUOTA_EXCEEDED') {
        await Future<void>.delayed(Duration(seconds: wait));
        return again();
      }
      throw const SpotifyException('Spotify pide una pausa. Intenta más tarde.', status: 429);
    }
    // Spotify's own message is in English and meant for developers.
    debugPrint('$method $path: ${r.statusCode} ${error['message']}');
    throw SpotifyException('Spotify respondió con un error (${r.statusCode}).', status: r.statusCode);
  }

  static dynamic _tryDecode(http.Response r) {
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      return null;
    }
  }
}
