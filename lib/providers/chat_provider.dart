import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../services/chat_history_service.dart';
import '../services/inference_service.dart';
import '../utils/constants.dart';
import '../utils/file_utils.dart';

final chatHistoryServiceProvider = Provider<ChatHistoryService>((ref) {
  return ChatHistoryService();
});

final inferenceServiceProvider = Provider<InferenceService>((ref) {
  return InferenceService();
});

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  return ChatNotifier(
    historyService: ref.read(chatHistoryServiceProvider),
    inferenceService: ref.read(inferenceServiceProvider),
  )..initialize();
});

class ChatState {
  const ChatState({
    this.sessions = const [],
    this.activeSessionId,
    this.isModelLoading = true,
    this.isGenerating = false,
    this.showDisclaimer = false,
    this.error,
  });

  final List<ChatSession> sessions;
  final String? activeSessionId;
  final bool isModelLoading;
  final bool isGenerating;
  final bool showDisclaimer;
  final String? error;

  ChatSession? get activeSession {
    if (activeSessionId == null) return null;
    for (final s in sessions) {
      if (s.id == activeSessionId) return s;
    }
    return null;
  }

  List<ChatMessage> get messages => activeSession?.messages ?? const [];

  ChatState copyWith({
    List<ChatSession>? sessions,
    String? activeSessionId,
    bool? isModelLoading,
    bool? isGenerating,
    bool? showDisclaimer,
    String? error,
    bool clearError = false,
  }) {
    return ChatState(
      sessions: sessions ?? this.sessions,
      activeSessionId: activeSessionId ?? this.activeSessionId,
      isModelLoading: isModelLoading ?? this.isModelLoading,
      isGenerating: isGenerating ?? this.isGenerating,
      showDisclaimer: showDisclaimer ?? this.showDisclaimer,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier({
    required ChatHistoryService historyService,
    required InferenceService inferenceService,
  }) : _historyService = historyService,
       _inferenceService = inferenceService,
       super(const ChatState());

  final ChatHistoryService _historyService;
  final InferenceService _inferenceService;
  final Uuid _uuid = const Uuid();

  StreamSubscription<String>? _streamSub;

  Future<void> initialize() async {
    try {
      final modelPath = await FileUtils.modelFilePath();
      await _inferenceService.loadModel(modelPath);

      var all = await _historyService.getSessions();
      var active = all.isNotEmpty ? all.first : await _createSession();
      if (active.messages.isEmpty) {
        active = active.copyWith(
          messages: [_buildGreetingMessage()],
          updatedAt: DateTime.now(),
        );
        await _saveUpdatedSession(active);
        all = await _historyService.getSessions();
      }
      final appBox = Hive.box(AppConstants.appBox);
      final showDisclaimer =
          !(appBox.get(AppConstants.disclaimerSeenKey) as bool? ?? false);

      state = state.copyWith(
        sessions: all.isNotEmpty ? all : [active],
        activeSessionId: active.id,
        isModelLoading: false,
        showDisclaimer: showDisclaimer,
      );
    } catch (e) {
      state = state.copyWith(
        isModelLoading: false,
        error: 'Failed to initialize chat: $e',
      );
    }
  }

  Future<void> acknowledgeDisclaimer() async {
    final appBox = Hive.box(AppConstants.appBox);
    await appBox.put(AppConstants.disclaimerSeenKey, true);
    state = state.copyWith(showDisclaimer: false);
  }

  Future<void> newChat() async {
    final created = await _createSession();
    final session = created.copyWith(
      messages: [_buildGreetingMessage()],
      updatedAt: DateTime.now(),
    );
    await _saveUpdatedSession(session);
    final sessions = [session, ...state.sessions]..sort(
      (a, b) => b.updatedAt.compareTo(a.updatedAt),
    );
    state = state.copyWith(sessions: sessions, activeSessionId: session.id);
  }

  Future<void> selectSession(String sessionId) async {
    state = state.copyWith(activeSessionId: sessionId);
  }

  Future<void> deleteSession(String sessionId) async {
    await _historyService.deleteSession(sessionId);
    var next = [...state.sessions]..removeWhere((s) => s.id == sessionId);
    if (next.isEmpty) {
      final created = await _createSession();
      next = [created];
    }
    next.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    state = state.copyWith(
      sessions: next,
      activeSessionId: next.first.id,
    );
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || state.isGenerating) return;
    final session = state.activeSession;
    if (session == null) return;

    final userMessage = ChatMessage(
      role: ChatRole.user,
      content: text.trim(),
      timestamp: DateTime.now(),
    );
    final assistantMessage = ChatMessage(
      role: ChatRole.assistant,
      content: '',
      timestamp: DateTime.now(),
    );

    final title = _generateTitle(session.title, userMessage.content);
    final updatedSession = session.copyWith(
      title: title,
      messages: [...session.messages, userMessage, assistantMessage],
      updatedAt: DateTime.now(),
    );
    await _saveUpdatedSession(updatedSession);
    state = state.copyWith(isGenerating: true, clearError: true);

    final history = updatedSession.messages
        .where((m) => m.content.trim().isNotEmpty)
        .map((m) => '${m.role.name}: ${m.content}')
        .toList();

    _streamSub = _inferenceService
        .streamCompletion(prompt: userMessage.content, history: history)
        .listen(
          _appendAssistantToken,
          onDone: () => state = state.copyWith(isGenerating: false),
          onError: (e) => state = state.copyWith(
            isGenerating: false,
            error: e.toString(),
          ),
        );
  }

  Future<void> stopGenerating() async {
    await _streamSub?.cancel();
    _streamSub = null;
    await _inferenceService.stopGeneration();
    state = state.copyWith(isGenerating: false);
  }

  Future<void> _appendAssistantToken(String token) async {
    final session = state.activeSession;
    if (session == null || session.messages.isEmpty) return;
    final msgs = [...session.messages];
    final last = msgs.last;
    if (last.role != ChatRole.assistant) return;
    msgs[msgs.length - 1] = last.copyWith(content: '${last.content}$token');
    final updated = session.copyWith(messages: msgs, updatedAt: DateTime.now());
    await _saveUpdatedSession(updated);
  }

  Future<void> _saveUpdatedSession(ChatSession session) async {
    await _historyService.upsertSession(session);
    final sessions = [...state.sessions];
    final index = sessions.indexWhere((s) => s.id == session.id);
    if (index >= 0) {
      sessions[index] = session;
    } else {
      sessions.add(session);
    }
    sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    state = state.copyWith(
      sessions: sessions.take(50).toList(),
      activeSessionId: session.id,
    );
  }

  Future<ChatSession> _createSession() async {
    final now = DateTime.now();
    final created = ChatSession(
      id: _uuid.v4(),
      title: 'New Chat',
      messages: const [],
      createdAt: now,
      updatedAt: now,
    );
    await _historyService.upsertSession(created);
    return created;
  }

  String _generateTitle(String oldTitle, String firstPrompt) {
    if (oldTitle != 'New Chat') return oldTitle;
    return firstPrompt.length > 30 ? '${firstPrompt.substring(0, 30)}...' : firstPrompt;
  }

  ChatMessage _buildGreetingMessage() {
    return ChatMessage(
      role: ChatRole.assistant,
      content:
          "Hi, I'm EarlAI. I run fully offline on your device, so your chats stay private.",
      timestamp: DateTime.now(),
    );
  }

  @override
  void dispose() {
    _streamSub?.cancel();
    _inferenceService.stopGeneration();
    super.dispose();
  }
}
