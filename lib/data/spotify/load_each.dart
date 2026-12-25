import 'spotify_exception.dart';

/// Runs [load] four at a time. Items that fail on their own (a private or
/// deleted playlist) are skipped; session, network and quota errors stop everything.
Future<List<T>> loadEach<A, T>(List<A> items, Future<T> Function(A) load) async {
  final out = <T>[];
  for (var i = 0; i < items.length; i += 4) {
    final results = await Future.wait(
      items.skip(i).take(4).map((item) async {
        try {
          return (await load(item),);
        } on SpotifyException catch (e) {
          if (e.stopsEverything) rethrow;
          return null;
        }
      }),
    );
    out.addAll(results.nonNulls.map((r) => r.$1));
  }
  return out;
}
