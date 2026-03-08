import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/app_theme.dart';
import 'providers/download_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/chat_screen.dart';
import 'screens/download_screen.dart';
import 'screens/splash_screen.dart';
import 'utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('app_box');
  await Hive.openBox<Map>(AppConstants.sessionsBox);

  runApp(const ProviderScope(child: OfflineChatApp()));
}

class OfflineChatApp extends ConsumerWidget {
  const OfflineChatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeProvider);
    final downloadState = ref.watch(downloadProvider);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: downloadState.isCheckingModel
          ? const SplashScreen()
          : downloadState.isModelReady
              ? const ChatScreen()
              : const DownloadScreen(),
    );
  }
}
