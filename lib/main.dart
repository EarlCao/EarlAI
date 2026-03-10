import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/app_theme.dart';
import 'providers/chat_provider.dart';
import 'providers/model_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/chat_screen.dart';
import 'screens/model_selection_screen.dart';
import 'screens/splash_screen.dart';
import 'utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox(AppConstants.appBox);
  await Hive.openBox<Map>(AppConstants.modelsBox);
  await Hive.openBox<Map>(AppConstants.sessionsBox);

  runApp(const ProviderScope(child: OfflineChatApp()));
}

class OfflineChatApp extends ConsumerWidget {
  const OfflineChatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);
    final modelState = ref.watch(modelManagerProvider);

    ref.listen<ModelManagerState>(modelManagerProvider, (prev, next) {
      final model = next.activeModel;
      if (model != null && model.localPath != null) {
        ref.read(chatProvider.notifier).setActiveModelPath(model.localPath!);
      }
    });

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: themeState.isDark ? ThemeMode.dark : ThemeMode.light,
      theme: AppTheme.light(themeState.lightPalette),
      darkTheme: AppTheme.dark(themeState.darkPalette),
      home: modelState.isInitializing
          ? const SplashScreen()
          : modelState.activeModel == null
              ? const ModelSelectionScreen()
              : const ChatScreen(),
    );
  }
}
