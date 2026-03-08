import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../utils/constants.dart';

final themeProvider = StateNotifierProvider<ThemeNotifier, bool>((ref) {
  return ThemeNotifier()..load();
});

class ThemeNotifier extends StateNotifier<bool> {
  ThemeNotifier() : super(false);

  Future<void> load() async {
    final box = Hive.box(AppConstants.appBox);
    state = (box.get(AppConstants.themeKey) as bool?) ?? false;
  }

  Future<void> toggleTheme() async {
    state = !state;
    final box = Hive.box(AppConstants.appBox);
    await box.put(AppConstants.themeKey, state);
  }
}
