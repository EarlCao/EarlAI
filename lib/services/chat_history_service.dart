import 'package:hive/hive.dart';

import '../models/chat_session.dart';
import '../utils/constants.dart';

class ChatHistoryService {
  Box<Map> get _box => Hive.box<Map>(AppConstants.sessionsBox);

  Future<List<ChatSession>> getSessions() async {
    final sessions = _box.values.map(ChatSession.fromMap).toList();
    sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return sessions;
  }

  Future<void> upsertSession(ChatSession session) async {
    await _box.put(session.id, session.toMap());
    await _trimToLimit(limit: 50);
  }

  Future<void> deleteSession(String sessionId) async {
    await _box.delete(sessionId);
  }

  Future<void> _trimToLimit({required int limit}) async {
    final sessions = await getSessions();
    if (sessions.length <= limit) return;
    for (final s in sessions.skip(limit)) {
      await _box.delete(s.id);
    }
  }
}
