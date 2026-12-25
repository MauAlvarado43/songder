import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Reads the main hue of a cover and returns a dark version of it. Lightness is
/// fixed, so white text reads well over any cover. Null if the image fails.
Future<Color?> coverColor(String url) async {
  if (_cache[url] case final c?) return c;
  final stream = ResizeImage(NetworkImage(url), width: 24, height: 24).resolve(ImageConfiguration.empty);
  final loaded = Completer<ui.Image?>();
  final listener = ImageStreamListener(
    (info, _) => loaded.isCompleted ? info.dispose() : loaded.complete(info.image),
    onError: (_, _) => loaded.isCompleted ? null : loaded.complete(null),
  );
  stream.addListener(listener);
  final image = await loaded.future;
  final pixels = await image?.toByteData();
  stream.removeListener(listener);
  image?.dispose();
  return pixels == null ? null : _cache[url] = mainColor(pixels);
}

final _cache = <String, Color>{};

/// [rgba] is 4 bytes per pixel. Pixels vote for their hue with their chroma.
Color mainColor(ByteData rgba) {
  const bins = 24;
  final votes = List.filled(bins, 0.0);
  final saturation = List.filled(bins, 0.0);
  final pixels = rgba.lengthInBytes ~/ 4;
  for (var i = 0; i < pixels; i++) {
    final c = Color.fromARGB(255, rgba.getUint8(i * 4), rgba.getUint8(i * 4 + 1), rgba.getUint8(i * 4 + 2));
    final hsv = HSVColor.fromColor(c);
    final chroma = hsv.saturation * hsv.value;
    if (chroma < .08) continue;
    final bin = (hsv.hue / 360 * bins).floor() % bins;
    votes[bin] += chroma;
    saturation[bin] += chroma * hsv.saturation;
  }
  var top = 0;
  for (var i = 1; i < bins; i++) {
    if (votes[i] > votes[top]) top = i;
  }
  final gray = votes.fold(0.0, (a, b) => a + b) < pixels * .02;
  final s = gray ? .06 : (.26 + saturation[top] / votes[top] * .45).clamp(0.0, .62);
  return HSLColor.fromAHSL(1, (top + .5) * 360 / bins, s, .25).toColor();
}
