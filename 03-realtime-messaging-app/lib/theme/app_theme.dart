import 'package:flutter/material.dart';

/// Warm pastel light theme for Realtime Chat (Cat & Dog theme).
class AppTheme {
  AppTheme._();

  // Brand & pet accent tokens
  static const Color primarySeed = Color(0xFFF59E0B);
  static const Color catAccent = Color(0xFFEAB308); // Pamuk (sunny yellow)
  static const Color dogAccent = Color(0xFFB45309); // Tarçın (warm cinnamon)

  // Warm cream palette
  static const Color background = Color(0xFFFFFBF7);
  static const Color surface = Colors.white;
  static const Color bubbleIncoming = Color(0xFFF5EFEA);
  static const Color border = Color(0xFFEDE3DC);
  static const Color textPrimary = Color(0xFF292524);
  static const Color textSecondary = Color(0xFF78716C);

  /// Returns high-contrast foreground color (dark on light yellow, white on dark).
  static Color foregroundOn(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.light
        ? textPrimary
        : Colors.white;
  }

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primarySeed,
      primary: dogAccent,
      surface: surface,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: dogAccent, width: 1.5),
        ),
      ),
    );
  }
}
