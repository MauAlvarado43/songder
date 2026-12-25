class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    this.cover,
    required this.ownerId,
    this.collaborative = false,
    this.snapshot = '',
  });

  final String id;
  final String name;
  final String? cover;
  final String ownerId;
  final bool collaborative;

  /// Changes every time the playlist does.
  final String snapshot;

  bool editableBy(String userId) => ownerId == userId || collaborative;

  /// Search results may contain nulls; those return null here too.
  static Playlist? parse(Object? json) {
    if (json is! Map || json['id'] is! String) return null;
    final images = json['images'] as List? ?? const [];
    return Playlist(
      id: json['id'],
      name: json['name'] ?? '',
      cover: images.isEmpty ? null : images.first['url'],
      ownerId: (json['owner'] as Map?)?['id'] ?? '',
      collaborative: json['collaborative'] == true,
      snapshot: json['snapshot_id'] ?? '',
    );
  }

  static List<Playlist> parseAll(Iterable<Object?> json) => json.map(parse).nonNulls.toList();
}
