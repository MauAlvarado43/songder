import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:songder/data/song.dart';
import 'package:songder/recommend/affinity.dart';

/// Lists shaped like real ones: genre lists by fans, plus party mixes that put
/// reggaeton next to pop.
void main() {
  Song song(String artist, int n) => Song(id: '$artist$n', title: '$artist song $n', artists: [artist], cover: '');
  String reggaeton(int n) => 'reggaeton $n';
  String pop(int n) => 'pop $n';

  List<Song> list(Random r, {required int genre, required int other}) => [
    // Squaring favors the first artists, as with real popularity.
    for (var i = 0; i < genre; i++) song(reggaeton((pow(r.nextDouble(), 2) * 40).floor()), r.nextInt(8)),
    for (var i = 0; i < other; i++) song(pop((pow(r.nextDouble(), 2) * 25).floor()), r.nextInt(8)),
  ];

  List<List<Song>> publicLists(Random r, {required int pure, required int mixed}) => [
    for (var i = 0; i < pure; i++) list(r, genre: 60 + r.nextInt(40), other: r.nextInt(5)),
    for (var i = 0; i < mixed; i++) list(r, genre: 25 + r.nextInt(20), other: 40 + r.nextInt(30)),
  ];

  ({int genre, int off}) count(Affinity a) {
    final artists = {
      for (final l in a.lists)
        for (final s in l.songs)
          if (a.fits(s)) s.artists.first,
    }..removeAll(a.weights.keys);
    return (
      genre: artists.where((x) => x.startsWith('reg')).length,
      off: artists.where((x) => x.startsWith('pop')).length,
    );
  }

  for (final (name, pure, mixed) in [('half the lists are mixes', 7, 7), ('most lists are mixes', 4, 10)]) {
    test('a reggaeton source keeps pop out when $name', () {
      var genre = 0, off = 0;
      for (var seed = 0; seed < 100; seed++) {
        final r = Random(seed);
        final source = [for (var i = 0; i < 50; i++) song(reggaeton(r.nextInt(15)), i)];
        final c = count(Affinity(publicLists(r, pure: pure, mixed: mixed), Affinity.fromSongs(source)));
        genre += c.genre;
        off += c.off;
      }
      printOnFailure('per run: ${genre / 100} reggaeton, ${off / 100} pop');
      expect(genre / 100, greaterThan(8));
      expect(off / 100, lessThan(1));
    });
  }

  test('a genre search keeps guests out', () {
    var off = 0;
    for (var seed = 0; seed < 100; seed++) {
      final lists = publicLists(Random(seed), pure: 9, mixed: 3);
      off += count(Affinity(lists, Affinity.fromLists(lists))).off;
    }
    printOnFailure('pop per run: ${off / 100}');
    expect(off / 100, lessThan(1));
  });

  test('a stray song does not open the door to its genre', () {
    final r = Random(1);
    final source = [for (var i = 0; i < 50; i++) song(reggaeton(i % 15), i), song(pop(0), 99)];
    final weights = Affinity.fromSongs(source);
    expect([weights[reggaeton(0)], weights[pop(0)]], [1, .5]);
    final a = Affinity(publicLists(r, pure: 6, mixed: 6), weights);
    expect(a.fits(song(pop(1), 1)), isFalse);
  });

  test('a source with several genres keeps them all', () {
    final r = Random(3);
    final source = [
      for (var i = 0; i < 30; i++) ...[song(reggaeton(i % 10), i), song(pop(i % 8), i)],
    ];
    final lists = [
      for (var i = 0; i < 5; i++) ...[list(r, genre: 80, other: 0), list(r, genre: 0, other: 80)],
    ];
    final c = count(Affinity(lists, Affinity.fromSongs(source)));
    expect([c.genre > 3, c.off > 3], [true, true]);
  });

  test('without coherent lists nothing fits', () {
    final a = Affinity(
      [
        [song('X', 1)],
      ],
      const {'y': 1},
    );
    expect(a.fits(song('X', 1)), isFalse);
  });
}
