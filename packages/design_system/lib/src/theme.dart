import 'package:flutter/material.dart';

/// Tokens from docs/BRAND_GUIDELINES.md. Dark green leads in both modes.
abstract final class BrandColors {
  static const primary = Color(0xFF0F5132);
  static const primaryDark = Color(0xFF4FC08A);
  static const onPrimaryDark = Color(0xFF062A1A);

  /// The tile of the mark, and the app bar.
  static const deepGreen = Color(0xFF0F3D2A);
  static const deepGreenDark = Color(0xFF10271C);
  static const accent = Color(0xFFFFC53D);

  static const ink = Color(0xFF10231A);
  static const inkDark = Color(0xFFE4EFE9);
  static const muted = Color(0xFF4A5D54);
  static const mutedDark = Color(0xFF9DB5A9);
  static const background = Color(0xFFF4F8F6);
  static const backgroundDark = Color(0xFF0A140F);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF12201A);

  static const success = Color(0xFF1B7A43);
  static const warning = Color(0xFF7A5C00);
  static const danger = Color(0xFFB3261E);
  static const info = Color(0xFF1F5FA8);
}

abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
}

abstract final class Radii {
  static const input = 6.0;
  static const card = 10.0;
  static const sheet = 16.0;
}

ThemeData khazantiTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: BrandColors.primary, brightness: brightness).copyWith(
    primary: dark ? BrandColors.primaryDark : BrandColors.primary,
    onPrimary: dark ? BrandColors.onPrimaryDark : Colors.white,
    surface: dark ? BrandColors.surfaceDark : BrandColors.surface,
    onSurface: dark ? BrandColors.inkDark : BrandColors.ink,
    onSurfaceVariant: dark ? BrandColors.mutedDark : BrandColors.muted,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.input));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? BrandColors.backgroundDark : BrandColors.background,
    appBarTheme: AppBarThemeData(
      backgroundColor: dark ? BrandColors.deepGreenDark : BrandColors.deepGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
    // Touch targets of at least 48 px on phones.
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(96, 48), shape: shape)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(96, 48), shape: shape)),
    inputDecorationTheme: InputDecorationThemeData(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.input))),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: scheme.outlineVariant)),
    ),
  );
}
