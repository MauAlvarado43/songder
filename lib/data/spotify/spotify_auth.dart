import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'spotify_config.dart';
import 'spotify_exception.dart';

/// Sign-in with Authorization Code + PKCE, and token refresh. No backend, no client secret.
class SpotifyAuth {
  SpotifyAuth(this._http, [this._storage = const FlutterSecureStorage()]);

  static final _tokenUrl = Uri.https('accounts.spotify.com', '/api/token');
  static const _tokensKey = 'spotify.tokens';
  static const _pendingKey = 'spotify.pending';

  final http.Client _http;
  final FlutterSecureStorage _storage;
  String? _access;
  String? _refresh;
  DateTime _expires = DateTime(0);
  Future<void>? _refreshing;

  bool get signedIn => _refresh != null;

  Future<void> restore() async {
    final saved = await _storage.read(key: _tokensKey);
    if (saved == null) return;
    final json = jsonDecode(saved) as Map;
    _access = json['access'];
    _refresh = json['refresh'];
    _expires = DateTime.fromMillisecondsSinceEpoch(json['expires']);
  }

  /// Page to open in the browser. The verifier is stored because Android may
  /// kill the app while the user signs in.
  Future<Uri> start() async {
    final verifier = _randomText(64);
    final state = _randomText(16);
    await _storage.write(key: _pendingKey, value: jsonEncode({'verifier': verifier, 'state': state}));
    return Uri.https('accounts.spotify.com', '/authorize', {
      'client_id': SpotifyConfig.clientId,
      'response_type': 'code',
      'redirect_uri': SpotifyConfig.redirectUri,
      'scope': SpotifyConfig.scopes.join(' '),
      'state': state,
      'code_challenge_method': 'S256',
      'code_challenge': _base64(sha256.convert(ascii.encode(verifier)).bytes),
    });
  }

  /// Handles the redirect back into the app.
  Future<void> finish(Uri callback) async {
    final saved = await _storage.read(key: _pendingKey);
    final pending = saved == null ? null : jsonDecode(saved) as Map;
    final params = callback.queryParameters;
    // Links that do not belong to this attempt never touch the pending sign-in.
    if (pending == null || pending['state'] != params['state']) {
      throw const SpotifyException('Ese inicio de sesión ya no es válido. Intenta conectar de nuevo.');
    }
    await _storage.delete(key: _pendingKey);
    final code = params['code'];
    if (code == null) throw const SpotifyException('No se conectó la cuenta.');
    await _requestToken({
      'grant_type': 'authorization_code',
      'code': code,
      'redirect_uri': SpotifyConfig.redirectUri,
      'code_verifier': pending['verifier'],
    });
  }

  Future<String> accessToken() async {
    if (_refresh == null) throw const SessionExpired();
    if (_expires.difference(DateTime.now()) < const Duration(minutes: 1)) {
      // One refresh at a time: the old refresh token may stop working once used.
      await (_refreshing ??= _requestToken({'grant_type': 'refresh_token', 'refresh_token': _refresh!})
          .whenComplete(() => _refreshing = null));
    }
    return _access!;
  }

  /// Forces a refresh on the next request.
  void invalidateAccess() => _expires = DateTime(0);

  Future<void> signOut() async {
    _access = _refresh = null;
    await _storage.delete(key: _tokensKey);
  }

  Future<void> _requestToken(Map<String, String> params) async {
    final http.Response r;
    try {
      r = await _http
          .post(_tokenUrl, body: {'client_id': SpotifyConfig.clientId, ...params})
          .timeout(const Duration(seconds: 20));
    } on Exception {
      throw const SpotifyException('No hay conexión con Spotify.');
    }
    final json = _tryDecode(r.body);
    if (r.statusCode != 200) {
      if (json['error'] == 'invalid_grant') {
        await signOut();
        throw const SessionExpired();
      }
      throw SpotifyException(
        'Spotify no aceptó el inicio de sesión (${json['error'] ?? r.statusCode}).',
        status: r.statusCode,
      );
    }
    _access = json['access_token'];
    _refresh = json['refresh_token'] ?? _refresh;
    _expires = DateTime.now().add(Duration(seconds: json['expires_in']));
    await _storage.write(
      key: _tokensKey,
      value: jsonEncode({'access': _access, 'refresh': _refresh, 'expires': _expires.millisecondsSinceEpoch}),
    );
  }

  static Map _tryDecode(String body) {
    try {
      return jsonDecode(body) as Map;
    } on Object {
      return const {};
    }
  }

  static String _randomText(int bytes) {
    final random = Random.secure();
    return _base64([for (var i = 0; i < bytes; i++) random.nextInt(256)]);
  }

  static String _base64(List<int> bytes) => base64UrlEncode(bytes).replaceAll('=', '');
}
