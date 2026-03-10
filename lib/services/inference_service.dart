import 'dart:async';
import 'dart:isolate';

import 'package:fllama/fllama.dart';

import '../models/chat_message.dart';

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
      nBatch: 256,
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
    required List<ChatMessage> messages,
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
      return buildConversationPrompt(messages: messages);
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
        final rawToken = result['token']?.toString() ??
            result['content']?.toString() ??
            result['text']?.toString();
        final token = sanitizeModelText(rawToken ?? '');
        if (token.isNotEmpty) {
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
          nPredict: 256,
          temperature: 0.7,
          topP: 0.9,
          topK: 40,
          penaltyRepeat: 1.05,
          stop: const ['</s>'],
          emitRealtimeCompletion: true,
        );
        if (outputBuffer.isEmpty && res != null) {
          final text = res['text']?.toString() ??
              res['content']?.toString() ??
              res['result']?.toString();
          final clean = sanitizeModelText(text ?? '');
          if (clean.isNotEmpty) {
            controller.add(clean);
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
  required List<ChatMessage> messages,
}) {
  const systemPrompt =
      'You are EarlAI, an offline assistant. Answer directly and do not include role tags.';
  final cleaned = <ChatMessage>[
    for (final m in messages)
      if (m.content.trim().isNotEmpty) m,
  ];
  return _formatLlama2Chat(systemPrompt, cleaned);
}

String _formatLlama2Chat(String systemPrompt, List<ChatMessage> messages) {
  final b = StringBuffer();
  b.write('<s>[INST] <<SYS>>\n');
  b.write(systemPrompt);
  b.write('\n<</SYS>>\n\n');

  for (var i = 0; i < messages.length; i++) {
    final m = messages[i];
    if (m.role == ChatRole.user) {
      b.write(m.content.trim());
      b.write(' [/INST]');
    } else {
      b.write(' ');
      b.write(m.content.trim());
      b.write(' </s><s>[INST] ');
    }
  }

  if (messages.isEmpty || messages.last.role == ChatRole.user) {
    // Ensure assistant turn is expected.
    b.write(' [/INST]');
  }
  return b.toString();
}

String sanitizeModelText(String raw) {
  var text = raw;
  if (text.isEmpty) return '';
  text = text
      .replaceAll('<s>', '')
      .replaceAll('[INST]', '')
      .replaceAll('[/INST]', '')
      .replaceAll('<<SYS>>', '')
      .replaceAll('<</SYS>>', '')
      .replaceAll('<|system|>', '')
      .replaceAll('<|assistant|>', '')
      .replaceAll('<|user|>', '')
      .replaceAll('</s>', '')
      .replaceAll('assistant:', '')
      .replaceAll('user:', '');
  text = text.replaceAll(
    'You are EarlAI, an offline assistant. Answer directly and do not include role tags.',
    '',
  );
  return text.trimLeft();
}
