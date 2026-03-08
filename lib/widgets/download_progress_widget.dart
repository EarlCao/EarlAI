import 'package:flutter/material.dart';

class DownloadProgressWidget extends StatelessWidget {
  const DownloadProgressWidget({
    super.key,
    required this.progress,
    required this.speedMBps,
  });

  final double progress;
  final double speedMBps;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LinearProgressIndicator(value: progress, minHeight: 10),
        const SizedBox(height: 12),
        Text(
          'Downloading... ${(progress * 100).toStringAsFixed(0)}%',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text('${speedMBps.toStringAsFixed(2)} MB/s'),
      ],
    );
  }
}
