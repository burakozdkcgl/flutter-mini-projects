import '../models/chat_message.dart';

/// Abstraction for chat message storage and separate user display-name lookup.
///
/// Screens depend on this interface (Open-Closed / Dependency Inversion),
/// allowing seamless switching between [InMemoryMessagingService] for local
/// development and [FirebaseMessagingService] for live cross-device sync.
abstract class MessagingService {
  /// Whether this service syncs with a remote backend (e.g. Firebase).
  bool get isRemote;

  /// Fetches all messages ordered chronologically.
  Future<List<ChatMessage>> fetchMessages();

  /// Sends a new message from [senderId] with [text].
  Future<ChatMessage> sendMessage({
    required String senderId,
    required String text,
  });

  /// Emits message list updates in real time.
  Stream<List<ChatMessage>> watchMessages({
    Duration interval = const Duration(seconds: 1),
  });

  /// Fetches the current `userId -> displayName` map.
  Future<Map<String, String>> fetchUserNames();

  /// Updates the display name for [userId] without altering past messages.
  Future<void> updateUserName(String userId, String displayName);

  /// Emits `userId -> displayName` updates in real time.
  Stream<Map<String, String>> watchUserNames({
    Duration interval = const Duration(seconds: 1),
  });

  /// Releases any resources held by this service.
  void dispose();
}
