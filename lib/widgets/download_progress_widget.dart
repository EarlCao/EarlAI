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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(value: progress),
        const SizedBox(height: 6),
        Text(
          '${(progress * 100).toStringAsFixed(0)}% • ${speedMBps.toStringAsFixed(2)} MB/s',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
