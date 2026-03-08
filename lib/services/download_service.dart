import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

class DownloadUpdate {
  const DownloadUpdate({
    required this.receivedBytes,
    required this.totalBytes,
    required this.progress,
    required this.speedMBps,
    this.isDone = false,
    this.error,
  });

  final int receivedBytes;
  final int totalBytes;
  final double progress;
  final double speedMBps;
  final bool isDone;
  final String? error;
}

class DownloadService {
  final Dio _dio = Dio();

  Stream<DownloadUpdate> downloadFile({
    required String url,
    required String savePath,
    required CancelToken cancelToken,
  }) {
    final controller = StreamController<DownloadUpdate>();
    final stopwatch = Stopwatch()..start();
    int lastBytes = 0;
    int lastMs = 0;

    Future<void>(() async {
      try {
        final output = File(savePath);
        await output.parent.create(recursive: true);

        await _dio.download(
          url,
          savePath,
          cancelToken: cancelToken,
          deleteOnError: true,
          onReceiveProgress: (received, total) {
            final elapsedMs = stopwatch.elapsedMilliseconds;
            final deltaBytes = received - lastBytes;
            final deltaMs = (elapsedMs - lastMs).clamp(1, 1 << 30);
            final speed = (deltaBytes / deltaMs) * 1000 / (1024 * 1024);
            lastBytes = received;
            lastMs = elapsedMs;

            controller.add(
              DownloadUpdate(
                receivedBytes: received,
                totalBytes: total,
                progress: total > 0 ? received / total : 0,
                speedMBps: speed,
              ),
            );
          },
        );

        controller.add(
          const DownloadUpdate(
            receivedBytes: 1,
            totalBytes: 1,
            progress: 1,
            speedMBps: 0,
            isDone: true,
          ),
        );
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) {
          controller.addError('Download canceled');
        } else {
          controller.addError(e.message ?? 'Download failed');
        }
      } catch (e) {
        controller.addError(e.toString());
      } finally {
        await controller.close();
      }
    });

    return controller.stream;
  }
}
