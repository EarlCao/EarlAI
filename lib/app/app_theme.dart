import 'package:flutter/material.dart';

@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.userBubble,
    required this.assistantBubble,
    required this.inputBorder,
    required this.sendButton,
    required this.historyBackground,
    required this.downloadPrimary,
    required this.downloadOutline,
  });

  final Color userBubble;
  final Color assistantBubble;
  final Color inputBorder;
  final Color sendButton;
  final Color historyBackground;
  final Color downloadPrimary;
  final Color downloadOutline;

  @override
  AppThemeColors copyWith({
    Color? userBubble,
    Color? assistantBubble,
    Color? inputBorder,
    Color? sendButton,
    Color? historyBackground,
    Color? downloadPrimary,
    Color? downloadOutline,
  }) {
    return AppThemeColors(
      userBubble: userBubble ?? this.userBubble,
      assistantBubble: assistantBubble ?? this.assistantBubble,
      inputBorder: inputBorder ?? this.inputBorder,
      sendButton: sendButton ?? this.sendButton,
      historyBackground: historyBackground ?? this.historyBackground,
      downloadPrimary: downloadPrimary ?? this.downloadPrimary,
      downloadOutline: downloadOutline ?? this.downloadOutline,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      userBubble: Color.lerp(userBubble, other.userBubble, t) ?? userBubble,
      assistantBubble:
          Color.lerp(assistantBubble, other.assistantBubble, t) ?? assistantBubble,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t) ?? inputBorder,
      sendButton: Color.lerp(sendButton, other.sendButton, t) ?? sendButton,
      historyBackground:
          Color.lerp(historyBackground, other.historyBackground, t) ?? historyBackground,
      downloadPrimary:
          Color.lerp(downloadPrimary, other.downloadPrimary, t) ?? downloadPrimary,
      downloadOutline:
          Color.lerp(downloadOutline, other.downloadOutline, t) ?? downloadOutline,
    );
  }
}

class AppTheme {
  static const AppThemeColors lightColors = AppThemeColors(
    userBubble: Color(0xFFE0F2F1),
    assistantBubble: Color(0xFFFFFFFF),
    inputBorder: Color(0xFF0C7A5B),
    sendButton: Color(0xFF0C7A5B),
    historyBackground: Color(0xFFF6F7F9),
    downloadPrimary: Color(0xFF0C7A5B),
    downloadOutline: Color(0xFF0C7A5B),
  );

  static const AppThemeColors darkColors = AppThemeColors(
    userBubble: Color(0xFF0E3A2D),
    assistantBubble: Color(0xFF1B1B1B),
    inputBorder: Color(0xFF2EE6A6),
    sendButton: Color(0xFF2EE6A6),
    historyBackground: Color(0xFF121212),
    downloadPrimary: Color(0xFF2EE6A6),
    downloadOutline: Color(0xFF2EE6A6),
  );

  static ThemeData light(AppThemeColors palette) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0C7A5B),
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: palette.historyBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF121212),
      elevation: 0.5,
      shadowColor: Colors.black12,
    ),
    inputDecorationTheme: InputDecorationTheme(
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: palette.inputBorder, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: palette.inputBorder, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.sendButton,
        foregroundColor: Colors.white,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.downloadOutline,
        side: BorderSide(color: palette.downloadOutline),
      ),
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 1.5,
      shadowColor: Colors.black12,
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: Colors.white),
    extensions: [palette],
  );

  static ThemeData dark(AppThemeColors palette) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2EE6A6),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: palette.historyBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF181818),
      foregroundColor: Color(0xFFF3F3F3),
      elevation: 0.5,
      shadowColor: Color(0xAA2EE6A6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: palette.inputBorder, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: palette.inputBorder, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.sendButton,
        foregroundColor: Colors.black,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.downloadOutline,
        side: BorderSide(color: palette.downloadOutline),
      ),
    ),
    cardTheme: const CardThemeData(
      color: Color(0xFF1B1B1B),
      elevation: 2,
      shadowColor: Color(0x662EE6A6),
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: Color(0xFF181818)),
    extensions: [palette],
  );
}
