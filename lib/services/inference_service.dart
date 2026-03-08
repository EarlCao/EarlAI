import 'dart:async';
import 'dart:isolate';

import 'package:fllama/fllama.dart';

class InferenceService {
  final Fllama? _fllama = Fllama.instance();
  StreamSubscription<Map<Object?, dynamic>>? _tokenSub;
  double? _contextId;
  String? _activeModelPath;
  bool _isGenerating = false;

  bool get hasLoadedModel => _activeModelPath != null && _contextId != null;

  Future<void> loadModel(String modelPath) async {
    await stopGeneration();
    if (_contextId != null && _activeModelPath == modelPath) {
      return;
    }
    if (_contextId != null) {
      await _fllama?.releaseContext(_contextId!);
      _contextId = null;
    }

    final context = await _fllama?.initContext(
      modelPath,
      nCtx: 2048,
      nBatch: 512,
      nThreads: 4,
      emitLoadProgress: true,
    );
    final id = context?['contextId'];
    if (id == null) {
      throw Exception('Failed to initialize model context.');
    }

    _contextId = (id as num).toDouble();
    _activeModelPath = modelPath;
  }

  Future<void> unloadModel() async {
    await stopGeneration();
    if (_contextId != null) {
      await _fllama?.releaseContext(_contextId!);
    }
    _contextId = null;
    _activeModelPath = null;
  }

  Future<void> stopGeneration() async {
    _isGenerating = false;
    await _tokenSub?.cancel();
    _tokenSub = null;
    if (_contextId != null) {
      await _fllama?.stopCompletion(contextId: _contextId!);
    }
  }

  Stream<String> streamCompletion({
    required String prompt,
    required List<String> history,
  }) {
    final contextId = _contextId;
    if (contextId == null) {
      return Stream<String>.error(
        'No active model context. Select a model first.',
      );
    }
    if (_isGenerating) {
      return Stream<String>.error('Generation already running.');
    }
    _isGenerating = true;

    final controller = StreamController<String>();
    final conversationFuture = Isolate.run<String>(() {
      return buildConversationPrompt(history: history, prompt: prompt);
    });
    final outputBuffer = StringBuffer();

    _tokenSub = _fllama?.onTokenStream?.listen((event) {
      final function = event['function']?.toString();
      final eventContextId = event['contextId'];
      final sameContext = eventContextId == null ||
          (eventContextId is num && eventContextId.toDouble() == contextId);
      if (!sameContext || function != 'completion') return;

      final result = event['result'];
      if (result is Map) {
        final token = result['token']?.toString() ??
            result['content']?.toString() ??
            result['text']?.toString();
        if (token != null && token.isNotEmpty) {
          outputBuffer.write(token);
          controller.add(token);
        }
      }
    });

    Future<void>(() async {
      try {
        final conversation = await conversationFuture;
        final res = await _fllama?.completion(
          contextId,
          prompt: conversation,
          nPredict: 512,
          temperature: 0.7,
          topP: 0.9,
          emitRealtimeCompletion: true,
        );
        if (outputBuffer.isEmpty && res != null) {
          final text = res['text']?.toString() ??
              res['content']?.toString() ??
              res['result']?.toString();
          if (text != null && text.isNotEmpty) {
            controller.add(text);
          }
        }
      } catch (e) {
        controller.addError(e.toString());
      } finally {
        _isGenerating = false;
        await _tokenSub?.cancel();
        _tokenSub = null;
        await controller.close();
      }
    });

    controller.onCancel = () async {
      await stopGeneration();
    };

    return controller.stream;
  }
}

String buildConversationPrompt({
  required List<String> history,
  required String prompt,
}) {
  final b = StringBuffer();
  for (final line in history.take(10)) {
    b.writeln(line);
  }
  b.writeln('user: $prompt');
  b.write('assistant:');
  return b.toString();
}
