import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/download_service.dart';
import '../utils/constants.dart';
import '../utils/file_utils.dart';

final downloadProvider = StateNotifierProvider<DownloadNotifier, DownloadState>((ref) {
  return DownloadNotifier(DownloadService())..initialize();
});

class DownloadState {
  const DownloadState({
    this.isCheckingModel = true,
    this.isDownloading = false,
    this.isModelReady = false,
    this.isReadyAnimation = false,
    this.progress = 0,
    this.speedMBps = 0,
    this.error,
  });

  final bool isCheckingModel;
  final bool isDownloading;
  final bool isModelReady;
  final bool isReadyAnimation;
  final double progress;
  final double speedMBps;
  final String? error;

  DownloadState copyWith({
    bool? isCheckingModel,
    bool? isDownloading,
    bool? isModelReady,
    bool? isReadyAnimation,
    double? progress,
    double? speedMBps,
    String? error,
    bool clearError = false,
  }) {
    return DownloadState(
      isCheckingModel: isCheckingModel ?? this.isCheckingModel,
      isDownloading: isDownloading ?? this.isDownloading,
      isModelReady: isModelReady ?? this.isModelReady,
      isReadyAnimation: isReadyAnimation ?? this.isReadyAnimation,
      progress: progress ?? this.progress,
      speedMBps: speedMBps ?? this.speedMBps,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class DownloadNotifier extends StateNotifier<DownloadState> {
  DownloadNotifier(this._downloadService) : super(const DownloadState());

  final DownloadService _downloadService;

  Future<void> initialize() async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final ready = await FileUtils.isModelReady();
    state = state.copyWith(isCheckingModel: false, isModelReady: ready);
    if (!ready) {
      unawaited(startDownloadIfNeeded());
    }
  }

  Future<void> startDownloadIfNeeded() async {
    if (state.isDownloading || state.isModelReady) return;
    state = state.copyWith(
      isDownloading: true,
      progress: 0,
      speedMBps: 0,
      clearError: true,
    );

    final modelPath = await FileUtils.modelFilePath();
    final cancelToken = CancelToken();
    try {
      await for (final update in _downloadService.downloadFile(
        url: AppConstants.modelUrl,
        savePath: modelPath,
        cancelToken: cancelToken,
      )) {
        state = state.copyWith(
          progress: update.progress,
          speedMBps: update.speedMBps,
        );
      }
      final file = File(modelPath);
      final ok = await file.exists() && await file.length() > 1024 * 1024;
      if (!ok) {
        throw Exception('Model file is incomplete. Please retry.');
      }
      state = state.copyWith(
        isDownloading: false,
        isReadyAnimation: true,
        progress: 1,
      );
      await Future<void>.delayed(const Duration(milliseconds: 900));
      state = state.copyWith(isModelReady: true, isReadyAnimation: false);
    } catch (e) {
      state = state.copyWith(
        isDownloading: false,
        error: 'Download failed: $e',
      );
    }
  }
}
