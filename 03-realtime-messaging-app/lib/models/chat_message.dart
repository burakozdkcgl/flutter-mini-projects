/// Represents one of the two chat participants in the 2-person chat.
class ChatUser {
  const ChatUser({
    required this.id,
    required this.displayName,
    required this.roleLabel,
  });

  final String id;
  final String displayName;
  final String roleLabel;

  ChatUser copyWith({String? displayName}) {
    return ChatUser(
      id: id,
      displayName: displayName ?? this.displayName,
      roleLabel: roleLabel,
    );
  }
}

/// Represents a single message stored by [senderId] (username is resolved separately).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;

  /// Parses a message entry from Firebase RTDB JSON.
  factory ChatMessage.fromJson(String id, Map<String, dynamic> json) {
    final rawTimestamp = json['timestamp'];
    DateTime parsedTime;
    if (rawTimestamp is int) {
      parsedTime = DateTime.fromMillisecondsSinceEpoch(rawTimestamp);
    } else if (rawTimestamp is String) {
      parsedTime = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    } else {
      parsedTime = DateTime.now();
    }

    return ChatMessage(
      id: id,
      senderId: (json['senderId'] as String?) ?? 'unknown',
      text: (json['text'] as String?) ?? '',
      timestamp: parsedTime,
    );
  }

  /// Serializes this message for Firebase RTDB `POST /messages.json`.
  Map<String, dynamic> toJson() {
    return {
      'senderId': senderId,
      'text': text,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  /// Formats [timestamp] as `HH:mm` (24-hour) for display inside bubbles.
  String get formattedTime {
    final local = timestamp.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatMessage &&
        other.id == id &&
        other.senderId == senderId &&
        other.text == text &&
        other.timestamp.millisecondsSinceEpoch ==
            timestamp.millisecondsSinceEpoch;
  }

  @override
  int get hashCode =>
      Object.hash(id, senderId, text, timestamp.millisecondsSinceEpoch);
}
