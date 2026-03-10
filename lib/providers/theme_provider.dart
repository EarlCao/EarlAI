import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../app/app_theme.dart';
import '../utils/constants.dart';

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeState>((ref) {
  return ThemeNotifier()..load();
});

class ThemeState {
  const ThemeState({
    required this.isDark,
    required this.lightPalette,
    required this.darkPalette,
  });

  final bool isDark;
  final AppThemeColors lightPalette;
  final AppThemeColors darkPalette;

  ThemeState copyWith({
    bool? isDark,
    AppThemeColors? lightPalette,
    AppThemeColors? darkPalette,
  }) {
    return ThemeState(
      isDark: isDark ?? this.isDark,
      lightPalette: lightPalette ?? this.lightPalette,
      darkPalette: darkPalette ?? this.darkPalette,
    );
  }

  AppThemeColors get activePalette => isDark ? darkPalette : lightPalette;
}

class ThemeNotifier extends StateNotifier<ThemeState> {
  ThemeNotifier()
      : super(
          const ThemeState(
            isDark: false,
            lightPalette: AppTheme.lightColors,
            darkPalette: AppTheme.darkColors,
          ),
        );

  Future<void> load() async {
    final box = Hive.box(AppConstants.appBox);
    final isDark = (box.get(AppConstants.themeKey) as bool?) ?? false;
    final light = _paletteFromMap(
          (box.get(AppConstants.themePaletteLightKey) as Map?)?.cast<String, int>(),
        ) ??
        AppTheme.lightColors;
    final dark = _paletteFromMap(
          (box.get(AppConstants.themePaletteDarkKey) as Map?)?.cast<String, int>(),
        ) ??
        AppTheme.darkColors;

    state = state.copyWith(isDark: isDark, lightPalette: light, darkPalette: dark);
  }

  Future<void> toggleTheme() async {
    final next = !state.isDark;
    state = state.copyWith(isDark: next);
    final box = Hive.box(AppConstants.appBox);
    await box.put(AppConstants.themeKey, next);
  }

  Future<void> updatePalette({
    required bool forDark,
    required AppThemeColors palette,
  }) async {
    state = forDark
        ? state.copyWith(darkPalette: palette)
        : state.copyWith(lightPalette: palette);
    final box = Hive.box(AppConstants.appBox);
    final map = _paletteToMap(palette);
    await box.put(
      forDark ? AppConstants.themePaletteDarkKey : AppConstants.themePaletteLightKey,
      map,
    );
  }

  Map<String, int> _paletteToMap(AppThemeColors p) {
    return {
      'userBubble': p.userBubble.toARGB32(),
      'assistantBubble': p.assistantBubble.toARGB32(),
      'inputBorder': p.inputBorder.toARGB32(),
      'sendButton': p.sendButton.toARGB32(),
      'historyBackground': p.historyBackground.toARGB32(),
      'downloadPrimary': p.downloadPrimary.toARGB32(),
      'downloadOutline': p.downloadOutline.toARGB32(),
    };
  }

  AppThemeColors? _paletteFromMap(Map<String, int>? map) {
    if (map == null) return null;
    return AppThemeColors(
      userBubble: Color(map['userBubble'] ?? AppTheme.lightColors.userBubble.toARGB32()),
      assistantBubble:
          Color(map['assistantBubble'] ?? AppTheme.lightColors.assistantBubble.toARGB32()),
      inputBorder: Color(map['inputBorder'] ?? AppTheme.lightColors.inputBorder.toARGB32()),
      sendButton: Color(map['sendButton'] ?? AppTheme.lightColors.sendButton.toARGB32()),
      historyBackground: Color(
        map['historyBackground'] ?? AppTheme.lightColors.historyBackground.toARGB32(),
      ),
      downloadPrimary:
          Color(map['downloadPrimary'] ?? AppTheme.lightColors.downloadPrimary.toARGB32()),
      downloadOutline:
          Color(map['downloadOutline'] ?? AppTheme.lightColors.downloadOutline.toARGB32()),
    );
  }
}
