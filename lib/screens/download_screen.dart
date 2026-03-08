import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/download_provider.dart';
import '../utils/constants.dart';
import '../widgets/download_progress_widget.dart';

class DownloadScreen extends ConsumerWidget {
  const DownloadScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(downloadProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.smart_toy_outlined, size: 84),
                const SizedBox(height: 16),
                Text(AppConstants.appName, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('Preparing your offline AI assistant...'),
                const SizedBox(height: 16),
                Text('${AppConstants.modelName} • ${(AppConstants.modelFileSizeBytes / 1e9).toStringAsFixed(1)} GB'),
                const SizedBox(height: 20),
                if (!state.isReadyAnimation)
                  DownloadProgressWidget(
                    progress: state.progress,
                    speedMBps: state.speedMBps,
                  ),
                if (state.isReadyAnimation)
                  Column(
                    children: [
                      const Icon(Icons.check_circle_outline, size: 56),
                      const SizedBox(height: 8),
                      Text(
                        'Ready!',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ).animate().scale(duration: 500.ms).fadeIn(),
                if (state.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    state.error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
