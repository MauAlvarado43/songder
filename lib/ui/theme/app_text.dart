import 'package:flutter/material.dart';

import 'app_colors.dart';

const appFont = 'SchibstedGrotesk';

/// Type scale. Black (900) is only for the wordmark and song titles.
abstract final class AppText {
  static const wordmark = TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -.7, color: Colors.white);
  static const song = TextStyle(
    fontSize: 25,
    fontWeight: FontWeight.w900,
    height: 1.15,
    letterSpacing: -.5,
    color: AppColors.ink,
  );
  static const artist = TextStyle(fontSize: 17, height: 1.35, color: AppColors.ink);
  static const heading = TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.2, color: AppColors.ink);
  static const item = TextStyle(fontSize: 16, height: 1.3, color: AppColors.ink);
  static const itemStrong = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.3, color: AppColors.ink);
  static const meta = TextStyle(fontSize: 14, height: 1.35, color: AppColors.muted);
}
