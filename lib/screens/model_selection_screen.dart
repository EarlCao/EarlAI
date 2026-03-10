import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/model_provider.dart';
import '../widgets/download_progress_widget.dart';
import '../widgets/app_logo.dart';
import 'about_screen.dart';
import 'chat_screen.dart';

class ModelSelectionScreen extends ConsumerWidget {
  const ModelSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(modelManagerProvider);
    final notifier = ref.read(modelManagerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Model'),
        actions: [
          IconButton(
            tooltip: 'About',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          const AppLogo(size: 48),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'We download the model once so EarlAI can run fully offline. '
              'After download, no internet is required and your data stays on this device.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      state.errorMessage!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                  IconButton(
                    onPressed: notifier.clearError,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: state.models.length,
              itemBuilder: (context, index) {
                final model = state.models[index];
                final progress =
                    state.downloadProgress[model.id] ?? const DownloadProgressState();
                final isDownloading = progress.status == DownloadStatus.downloading;

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(model.name, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(model.description),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(label: Text(model.prettySizeGb)),
                            Chip(label: Text(model.quantization)),
                            Chip(label: Text('${model.ramRequirementGb.toStringAsFixed(1)} GB RAM')),
                          ],
                        ),
                        if (isDownloading) ...[
                          const SizedBox(height: 10),
                          DownloadProgressWidget(
                            progress: progress.progress,
                            speedMBps: progress.speedMBps,
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (!model.isDownloaded && !isDownloading && !progress.isPaused)
                              FilledButton(
                                onPressed: () => notifier.downloadModel(model),
                                child: const Text('Download'),
                              ),
                            if (isDownloading)
                              OutlinedButton(
                                onPressed: () => notifier.cancelDownload(model.id),
                                child: const Text('Pause'),
                              ),
                            if (progress.isPaused && !model.isDownloaded)
                              FilledButton(
                                onPressed: () => notifier.resumeDownload(model),
                                child: const Text('Resume'),
                              ),
                            if (model.isDownloaded) ...[
                              FilledButton(
                                onPressed: () async {
                                  await notifier.setActiveModel(model.id);
                                  if (context.mounted) {
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const ChatScreen(),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('Use Model'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => notifier.deleteModel(model),
                                child: const Text('Delete'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
