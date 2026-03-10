import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/llm_model.dart';
import '../services/download_service.dart';
import '../utils/constants.dart';
import '../utils/file_utils.dart';

final modelManagerProvider =
    StateNotifierProvider<ModelManagerNotifier, ModelManagerState>((ref) {
  return ModelManagerNotifier(DownloadService())..initialize();
});

enum DownloadStatus { idle, downloading, downloaded, failed, canceled }

class DownloadProgressState {
  const DownloadProgressState({
    this.status = DownloadStatus.idle,
    this.progress = 0,
    this.speedMBps = 0,
    this.isPaused = false,
    this.error,
  });

  final DownloadStatus status;
  final double progress;
  final double speedMBps;
  final bool isPaused;
  final String? error;
}

class ModelManagerState {
  const ModelManagerState({
    required this.models,
    this.activeModelId,
    this.downloadProgress = const {},
    this.isInitializing = true,
    this.errorMessage,
  });

  final List<LlmModel> models;
  final String? activeModelId;
  final Map<String, DownloadProgressState> downloadProgress;
  final bool isInitializing;
  final String? errorMessage;

  LlmModel? get activeModel {
    if (activeModelId == null) return null;
    for (final m in models) {
      if (m.id == activeModelId) return m;
    }
    return null;
  }

  List<LlmModel> get downloadedModels =>
      models.where((m) => m.isDownloaded).toList();

  ModelManagerState copyWith({
    List<LlmModel>? models,
    String? activeModelId,
    Map<String, DownloadProgressState>? downloadProgress,
    bool? isInitializing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ModelManagerState(
      models: models ?? this.models,
      activeModelId: activeModelId ?? this.activeModelId,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      isInitializing: isInitializing ?? this.isInitializing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ModelManagerNotifier extends StateNotifier<ModelManagerState> {
  ModelManagerNotifier(this._downloadService)
      : super(const ModelManagerState(models: _curatedModels));

  final DownloadService _downloadService;
  final Map<String, CancelToken> _cancelTokens = {};

  Future<void> initialize() async {
    try {
      final modelsBox = Hive.box<Map>(AppConstants.modelsBox);
      final appBox = Hive.box(AppConstants.appBox);
      final stored = modelsBox.values.map(LlmModel.fromMap).toList();
      final byId = {for (final m in stored) m.id: m};
      final merged = await Future.wait(_curatedModels.map((m) async {
        final s = byId[m.id];
        if (s == null) return m;
        final path = s.localPath;
        final ok = path != null && await FileUtils.fileLooksValid(path);
        return m.copyWith(
          localPath: ok ? path : null,
          downloadedAt: ok ? s.downloadedAt : null,
        );
      }));

      final activeId = appBox.get(AppConstants.activeModelKey) as String?;
      state = state.copyWith(
        models: merged,
        activeModelId: activeId,
        isInitializing: false,
      );
    } catch (e) {
      state = state.copyWith(
        isInitializing: false,
        errorMessage: 'Failed to load models: $e',
      );
    }
  }

  Future<void> downloadModel(LlmModel model) async {
    if (_cancelTokens.containsKey(model.id)) return;
    try {
      final dir = await FileUtils.modelDirPath();
      final savePath = '$dir/${model.fileName}';
      final existingBytes =
          await File(savePath).exists() ? await File(savePath).length() : 0;

      final cancelToken = CancelToken();
      _cancelTokens[model.id] = cancelToken;
      _setProgress(
        model.id,
        const DownloadProgressState(status: DownloadStatus.downloading, isPaused: false),
      );

      await for (final update in _downloadService.downloadFile(
        url: model.url,
        savePath: savePath,
        cancelToken: cancelToken,
        resumeFromBytes: existingBytes,
      )) {
        _setProgress(
          model.id,
          DownloadProgressState(
            status: update.isDone ? DownloadStatus.downloaded : DownloadStatus.downloading,
            progress: update.progress,
            speedMBps: update.speedMBps,
            isPaused: false,
          ),
        );
      }

      final ok = await FileUtils.fileLooksValid(savePath);
      if (!ok) {
        throw Exception('Downloaded file is incomplete.');
      }

      final updated = model.copyWith(
        localPath: savePath,
        downloadedAt: DateTime.now(),
      );
      _replaceModel(updated);
      await _persistModel(updated);
    } catch (e) {
      final isCancel = e.toString().contains('canceled');
      _setProgress(
        model.id,
        DownloadProgressState(
          status: isCancel ? DownloadStatus.canceled : DownloadStatus.failed,
          progress: 0,
          speedMBps: 0,
          isPaused: isCancel,
          error: e.toString(),
        ),
      );
      state = state.copyWith(errorMessage: 'Download failed: $e');
    } finally {
      _cancelTokens.remove(model.id);
    }
  }

  void cancelDownload(String modelId) {
    _cancelTokens[modelId]?.cancel();
    _cancelTokens.remove(modelId);
    final current = state.downloadProgress[modelId];
    if (current != null) {
      _setProgress(
        modelId,
        DownloadProgressState(
          status: DownloadStatus.canceled,
          progress: current.progress,
          speedMBps: 0,
          isPaused: true,
        ),
      );
    }
  }

  Future<void> resumeDownload(LlmModel model) async {
    await downloadModel(model);
  }

  Future<void> deleteModel(LlmModel model) async {
    if (model.localPath != null) {
      final file = File(model.localPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    _setProgress(model.id, const DownloadProgressState());
    final updated = model.copyWith(localPath: null, downloadedAt: null);
    _replaceModel(updated);
    await Hive.box<Map>(AppConstants.modelsBox).delete(model.id);

    if (state.activeModelId == model.id) {
      await Hive.box(AppConstants.appBox).delete(AppConstants.activeModelKey);
      state = state.copyWith(activeModelId: null);
    }
  }

  Future<void> setActiveModel(String modelId) async {
    final model = state.models.firstWhere((m) => m.id == modelId);
    if (!model.isDownloaded) {
      state = state.copyWith(errorMessage: 'Model is not downloaded yet.');
      return;
    }
    await Hive.box(AppConstants.appBox).put(AppConstants.activeModelKey, modelId);
    state = state.copyWith(activeModelId: modelId, clearError: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void _setProgress(String modelId, DownloadProgressState progress) {
    final next = Map<String, DownloadProgressState>.from(state.downloadProgress)
      ..[modelId] = progress;
    state = state.copyWith(downloadProgress: next);
  }

  void _replaceModel(LlmModel updated) {
    final next = state.models.map((m) => m.id == updated.id ? updated : m).toList();
    state = state.copyWith(models: next);
  }

  Future<void> _persistModel(LlmModel model) async {
    await Hive.box<Map>(AppConstants.modelsBox).put(model.id, model.toMap());
  }

}

const List<LlmModel> _curatedModels = [
  LlmModel(
    id: 'tinyllama-1.1b-q4km',
    name: 'TinyLlama 1.1B (Q4_K_M)',
    description: 'Very fast and tiny model for basic offline interactions.',
    url:
        'https://huggingface.co/TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF/resolve/main/tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf',
    fileName: 'tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf',
    fileSizeBytes: 700000000,
    quantization: 'Q4_K_M',
    ramRequirementGb: 1.6,
  ),
  LlmModel(
    id: 'phi3-mini-q4km',
    name: 'Phi-3 Mini (Q4_K_M)',
    description: 'Balanced quality and speed for mobile inference.',
    url:
        'https://huggingface.co/microsoft/Phi-3-mini-4k-instruct-gguf/resolve/main/Phi-3-mini-4k-instruct-q4_k_m.gguf',
    fileName: 'phi3-mini-4k-instruct-q4_k_m.gguf',
    fileSizeBytes: 2400000000,
    quantization: 'Q4_K_M',
    ramRequirementGb: 4.0,
  ),
  LlmModel(
    id: 'mistral-7b-instruct-q4km',
    name: 'Mistral 7B Instruct (Q4_K_M)',
    description: 'Higher quality output, larger memory footprint.',
    url:
        'https://huggingface.co/TheBloke/Mistral-7B-Instruct-v0.2-GGUF/resolve/main/mistral-7b-instruct-v0.2.Q4_K_M.gguf',
    fileName: 'mistral-7b-instruct-v0.2.Q4_K_M.gguf',
    fileSizeBytes: 4300000000,
    quantization: 'Q4_K_M',
    ramRequirementGb: 7.5,
  ),
];
