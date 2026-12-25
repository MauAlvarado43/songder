enum SourceKind { demo, likedSongs, topSongs, playlist, search }

/// Where recommendations start from.
class SongSource {
  const SongSource(this.kind, this.label, [this.value = '']);

  static const likedSongs = SongSource(SourceKind.likedSongs, 'Tus me gusta');
  static const topSongs = SongSource(SourceKind.topSongs, 'Lo que más escuchas');
  static const demos = [
    SongSource(SourceKind.demo, 'Demo'),
    SongSource(SourceKind.demo, 'Rock', 'rock'),
    SongSource(SourceKind.demo, 'Pop', 'pop'),
    SongSource(SourceKind.demo, 'Clásicos', 'classics'),
  ];
  static const genres = [
    'Indie', 'Rock en español', 'Pop', 'Hip hop', 'R&B', 'Electrónica', 'House', 'Reggaetón', //
    'Corridos tumbados', 'Cumbia', 'Metal', 'Jazz', 'Lo-fi', 'K-pop',
  ];

  SongSource.search(String query) : this(SourceKind.search, query, query);
  SongSource.playlist(String id, String name) : this(SourceKind.playlist, name, id);

  final SourceKind kind;
  final String label;

  /// Playlist id, search text or demo tag.
  final String value;

  List<String> encode() => [kind.name, label, value];

  static SongSource? decode(List<String>? s) {
    final kind = s?.length == 3 ? SourceKind.values.asNameMap()[s![0]] : null;
    return kind == null ? null : SongSource(kind, s![1], s[2]);
  }

  @override
  bool operator ==(Object other) => other is SongSource && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);
}
