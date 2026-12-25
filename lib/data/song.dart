/// A track, reduced to what the app shows and saves.
class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artists,
    required this.cover,
    this.playedWith = const [],
  });

  final String id;
  final String title;
  final List<String> artists;
  final String cover;

  /// Artists from the user's source that share playlists with this song.
  final List<String> playedWith;

  String get uri => 'spotify:track:$id';
  Uri get url => Uri.parse('https://open.spotify.com/track/$id');
  String get artistLine => artists.join(', ');

  /// For comparing artists.
  Iterable<String> get artistKeys => artists.map(normalizeArtist);

  String get fingerprint => _fingerprint(title, artists);

  /// One per artist. Songs that share a key are the same one, whatever the release.
  Set<String> get keys => keysOf(fingerprint).toSet();

  bool sameAs(Song other) => keys.any(other.keys.contains);

  static const separator = '\t';

  /// What releases add after the title: " - Remastered 2011", "(Live)", " feat. X".
  static final _versionSuffix = RegExp(r'(?<=\S)\s*(\s-\s|[(\[]|\s(feat|ft)\.?\s).*$');

  /// Title without version notes, then every artist.
  static String _fingerprint(String title, List<String> artists) =>
      [normalizeTitle(title), ...artists.map(normalizeArtist)].join(separator);

  /// Lowercase, without accents, version notes or punctuation.
  static String normalizeTitle(String title) {
    final base = _unaccented(title.toLowerCase()).replaceFirst(_versionSuffix, '');
    final words = base.replaceAll(_punctuation, ' ').trim();
    return words.isEmpty ? base.trim() : words;
  }

  /// Keeps punctuation, since it is also used to search: "P!nk".
  static String normalizeArtist(String name) => _unaccented(name.toLowerCase()).trim();

  static final _punctuation = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
  static final _accented = RegExp('[à-öø-ÿ]');
  static const _plain = {
    'àáâãäå': 'a', 'ç': 'c', 'èéêë': 'e', 'ìíîï': 'i', 'ñ': 'n', 'òóôõöø': 'o', 'ùúûü': 'u', 'ýÿ': 'y', //
  };
  static final _letters = {
    for (final MapEntry(:key, :value) in _plain.entries)
      for (final c in key.split('')) c: value,
  };

  static String _unaccented(String s) => s.replaceAllMapped(_accented, (m) => _letters[m[0]] ?? m[0]!);

  /// One key per artist, since releases may credit them in another order.
  static Iterable<String> keysOf(String fingerprint) {
    final parts = fingerprint.split(separator);
    return parts.skip(1).map((artist) => '${parts.first}$separator$artist');
  }

  /// Fingerprint of any track, also local files or ones without a cover. Empty if unreadable.
  static String fingerprintOf(Object? json) {
    final t = json is Map ? json['item'] ?? json['track'] ?? json : null;
    if (t is! Map || t['name'] is! String) return '';
    final artists = [
      for (final a in t['artists'] as List? ?? const [])
        if (a['name'] case final String name) name,
    ];
    return artists.isEmpty ? '' : _fingerprint(t['name'], artists);
  }

  Song withPlayedWith(List<String> names) =>
      Song(id: id, title: title, artists: artists, cover: cover, playedWith: names);

  /// Reads a track or a playlist item wrapping one. Null for episodes, local files and removed tracks.
  static Song? parse(Object? json) {
    if (json is! Map) return null;
    final t = json['item'] ?? json['track'] ?? json;
    if (t is! Map || t['type'] != 'track' || t['id'] is! String || t['is_local'] == true) return null;
    final images = (t['album'] as Map?)?['images'] as List? ?? const [];
    final artists = [for (final a in t['artists'] as List? ?? const []) a['name'] as String];
    if (images.isEmpty || artists.isEmpty) return null;
    return Song(id: t['id'], title: t['name'], artists: artists, cover: images.first['url']);
  }

  static List<Song> parseAll(Iterable<Object?> json) => json.map(parse).nonNulls.toList();
}
