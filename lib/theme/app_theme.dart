import 'package:flutter/material.dart';

class AppTheme {
  // ===== LIGHT (GREEN) =====
  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'Cairo', // <-- Add this for Arabic support
    colorScheme: const ColorScheme.light(
      primary: Color(0xFF2E7D32), // Elegant green
      secondary: Color(0xFF66BB6A),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF2E7D32),
      foregroundColor: Colors.white,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      selectedItemColor: Color(0xFF2E7D32),
      unselectedItemColor: Colors.black54,
    ),
  );

  // ===== DARK (BLUE) =====
  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF121212),
    fontFamily: 'Cairo', // <-- Add this for Arabic support
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF2196F3), // Clean blue
      secondary: Color(0xFF90CAF9),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E1E1E),
      foregroundColor: Colors.white,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      selectedItemColor: Color(0xFF2196F3),
      unselectedItemColor: Colors.grey,
    ),
  );
}
