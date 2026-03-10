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
    int resumeFromBytes = 0,
  }) {
    final controller = StreamController<DownloadUpdate>();
    final stopwatch = Stopwatch()..start();
    int lastBytes = resumeFromBytes;
    int lastMs = 0;

    Future<void>(() async {
      try {
        final output = File(savePath);
        await output.parent.create(recursive: true);

        await _dio.download(
          url,
          savePath,
          options: Options(
            headers: resumeFromBytes > 0 ? {'range': 'bytes=$resumeFromBytes-'} : null,
          ),
          cancelToken: cancelToken,
          deleteOnError: false,
          fileAccessMode:
              resumeFromBytes > 0 ? FileAccessMode.append : FileAccessMode.write,
          onReceiveProgress: (received, total) {
            final elapsedMs = stopwatch.elapsedMilliseconds;
            final adjustedReceived = received + resumeFromBytes;
            final adjustedTotal = total > 0 ? total + resumeFromBytes : total;
            final deltaBytes = adjustedReceived - lastBytes;
            final deltaMs = (elapsedMs - lastMs).clamp(1, 1 << 30);
            final speed = (deltaBytes / deltaMs) * 1000 / (1024 * 1024);
            lastBytes = adjustedReceived;
            lastMs = elapsedMs;

            controller.add(
              DownloadUpdate(
                receivedBytes: adjustedReceived,
                totalBytes: adjustedTotal,
                progress: adjustedTotal > 0 ? adjustedReceived / adjustedTotal : 0,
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
          controller.addError('Download paused');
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
