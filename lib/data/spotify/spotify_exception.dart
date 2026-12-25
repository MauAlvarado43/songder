/// A failed request. [message] is ready to show.
class SpotifyException implements Exception {
  const SpotifyException(this.message, {this.status = 0});

  final String message;
  final int status;

  /// Retrying other requests right away would fail the same way.
  bool get stopsEverything => status == 401 || status == 429 || status == 0;

  @override
  String toString() => message;
}

/// The refresh token expired or was revoked: the user has to sign in again.
class SessionExpired extends SpotifyException {
  const SessionExpired() : super('Tu sesión de Spotify terminó. Conéctate de nuevo.', status: 401);
}
