/// App registered at developer.spotify.com/dashboard. The id is public: PKCE uses no client secret.
abstract final class SpotifyConfig {
  static const clientId = 'd3cf71f8c68b4580a8e28b91d2a27278';

  /// Must be listed under "Redirect URIs" in the dashboard and match the
  /// intent filter in AndroidManifest.xml.
  static const redirectUri = 'songder-login://callback';

  static const scopes = [
    'user-library-read',
    'user-library-modify',
    'user-top-read',
    'playlist-read-private',
    'playlist-read-collaborative',
    'playlist-modify-private',
    'playlist-modify-public',
  ];
}
