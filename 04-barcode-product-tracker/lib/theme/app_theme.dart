import 'package:flutter/material.dart';

/// Warm Supermarket Shelf-Tag & Receipt theme definitions and category helpers.
class AppTheme {
  static const Color paperBackground = Color(0xFFFAF7F2);
  static const Color marketGreen = Color(0xFF1B6B4A);
  static const Color shelfAmber = Color(0xFFD97706);
  static const Color awningRed = Color(0xFFC62828);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: marketGreen,
      brightness: Brightness.light,
      surface: Colors.white,
    ).copyWith(
      primary: marketGreen,
      secondary: shelfAmber,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF4EFE6),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paperBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: paperBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE6DFD3)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: marketGreen,
        foregroundColor: Colors.white,
      ),
    );
  }

  static IconData categoryIcon(String category) {
    switch (category.trim().toLowerCase()) {
      case 'dairy':
        return Icons.egg_alt_outlined;
      case 'beverages':
        return Icons.local_cafe_outlined;
      case 'bakery':
        return Icons.bakery_dining_outlined;
      case 'pantry':
        return Icons.kitchen_outlined;
      case 'cleaning':
        return Icons.cleaning_services_outlined;
      case 'snacks':
        return Icons.cookie_outlined;
      case 'produce':
        return Icons.eco_outlined;
      case 'butcher':
        return Icons.set_meal_outlined;
      default:
        return Icons.shopping_bag_outlined;
    }
  }

  static Color categoryColor(String category) {
    switch (category.trim().toLowerCase()) {
      case 'dairy':
        return const Color(0xFF2563EB);
      case 'beverages':
        return const Color(0xFF92400E);
      case 'bakery':
        return const Color(0xFFD97706);
      case 'pantry':
        return const Color(0xFF65A30D);
      case 'cleaning':
        return const Color(0xFF0891B2);
      case 'snacks':
        return const Color(0xFFDB2777);
      case 'produce':
        return const Color(0xFF15803D);
      case 'butcher':
        return const Color(0xFFB91C1C);
      default:
        return marketGreen;
    }
  }
}
