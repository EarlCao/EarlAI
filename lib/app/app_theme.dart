import 'package:flutter/material.dart';

class AppTheme {
  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0C7A5B),
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: const Color(0xFFF6F7F9),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF121212),
      elevation: 0.5,
      shadowColor: Colors.black12,
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 1.5,
      shadowColor: Colors.black12,
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: Colors.white),
  );

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2EE6A6),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF121212),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF181818),
      foregroundColor: Color(0xFFF3F3F3),
      elevation: 0.5,
      shadowColor: Color(0xAA2EE6A6),
    ),
    cardTheme: const CardThemeData(
      color: Color(0xFF1B1B1B),
      elevation: 2,
      shadowColor: Color(0x662EE6A6),
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: Color(0xFF181818)),
  );
}
