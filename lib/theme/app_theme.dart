import 'package:flutter/material.dart';

/// NearBuy colors: green and white (light), green on dark grey (dark).
class AppTheme {
  static const _green = Color(0xFF2E7D32);
  static const _lightGreen = Color(0xFF66BB6A);

  static ThemeData _base(ColorScheme scheme, Color appBar, Color scaffold) => ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: scaffold,
        fontFamily: 'Cairo',
        appBarTheme: AppBarTheme(
          backgroundColor: appBar,
          foregroundColor: Colors.white,
          centerTitle: false,
          elevation: 0,
          titleTextStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        navigationBarTheme: NavigationBarThemeData(
          indicatorColor: scheme.primary.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.all(const TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        cardTheme: CardThemeData(color: scheme.surfaceContainerLow, surfaceTintColor: Colors.transparent),
        snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
        inputDecorationTheme: InputDecorationTheme(
          fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        ),
      );

  static final ThemeData lightTheme = _base(
    ColorScheme.fromSeed(seedColor: _green, primary: _green, secondary: _lightGreen, brightness: Brightness.light)
        .copyWith(surface: Colors.white, surfaceContainerLow: Colors.white),
    _green,
    const Color(0xFFF6F8F6),
  );

  static final ThemeData darkTheme = _base(
    ColorScheme.fromSeed(seedColor: _green, primary: _lightGreen, secondary: _green, brightness: Brightness.dark),
    const Color(0xFF1B5E20),
    const Color(0xFF121212),
  );
}
