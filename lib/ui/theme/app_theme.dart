import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text.dart';

/// Shadow of the cards, the only things that float.
const cardShadow = [BoxShadow(color: Color(0x40000000), blurRadius: 30, offset: Offset(0, 14))];

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.sun,
    primary: AppColors.ink,
    onPrimary: Colors.white,
    secondary: AppColors.sun,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: appFont,
    scaffoldBackgroundColor: AppColors.ground,
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      showDragHandle: true,
      dragHandleColor: Color(0xFFCFC9D4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.sun,
        foregroundColor: AppColors.ink,
        minimumSize: const Size(48, 46),
        textStyle: AppText.itemStrong.copyWith(fontFamily: appFont),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size(48, 46),
        textStyle: AppText.itemStrong.copyWith(fontFamily: appFont),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.field,
      hintStyle: AppText.item.copyWith(color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: AppText.item.copyWith(color: Colors.white, fontFamily: appFont),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
