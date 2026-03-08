enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
  });

  final ChatRole role;
  final String content;
  final DateTime timestamp;

  ChatMessage copyWith({String? content}) {
    return ChatMessage(
      role: role,
      content: content ?? this.content,
      timestamp: timestamp,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'role': role.name,
      'content': content,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ChatMessage.fromMap(Map map) {
    return ChatMessage(
      role: (map['role'] == ChatRole.user.name) ? ChatRole.user : ChatRole.assistant,
      content: map['content'] as String? ?? '',
      timestamp: DateTime.tryParse(map['timestamp'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
