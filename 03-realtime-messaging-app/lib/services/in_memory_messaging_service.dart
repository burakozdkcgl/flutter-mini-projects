import 'dart:async';

import '../models/chat_message.dart';
import 'messaging_service.dart';

/// Local in-memory implementation of [MessagingService].
///
/// Messages are stored by `senderId` while display names are stored
/// separately in [_userNames], so renaming a user updates all their messages.
class InMemoryMessagingService implements MessagingService {
  InMemoryMessagingService({
    List<ChatMessage>? initialMessages,
    Map<String, String>? initialUserNames,
  })  : _messages = List<ChatMessage>.from(
          initialMessages ?? _defaultSeedMessages(),
        ),
        _userNames = Map<String, String>.from(
          initialUserNames ?? const {'user1': 'User 1', 'user2': 'User 2'},
        );

  final List<ChatMessage> _messages;
  final Map<String, String> _userNames;
  final StreamController<List<ChatMessage>> _messagesController =
      StreamController<List<ChatMessage>>.broadcast();
  final StreamController<Map<String, String>> _usersController =
      StreamController<Map<String, String>>.broadcast();
  int _nextId = 1;

  static List<ChatMessage> _defaultSeedMessages() {
    final now = DateTime.now();
    return [
      ChatMessage(
        id: 'seed-1',
        senderId: 'user2',
        text: 'Selam! Uygulama şu an yerel demo modunda çalışıyor.',
        timestamp: now.subtract(const Duration(minutes: 2)),
      ),
      ChatMessage(
        id: 'seed-2',
        senderId: 'user1',
        text: 'Harika! Sağ üstten kullanıcı değiştirip iki taraflı test edebiliriz.',
        timestamp: now.subtract(const Duration(minutes: 1)),
      ),
    ];
  }

  @override
  bool get isRemote => false;

  @override
  Future<List<ChatMessage>> fetchMessages() async {
    return List<ChatMessage>.unmodifiable(_messages);
  }

  @override
  Future<ChatMessage> sendMessage({
    required String senderId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(text, 'text', 'Message text cannot be empty.');
    }

    final created = ChatMessage(
      id: 'local-${_nextId++}',
      senderId: senderId,
      text: trimmed,
      timestamp: DateTime.now(),
    );

    _messages.add(created);
    if (!_messagesController.isClosed) {
      _messagesController.add(List<ChatMessage>.unmodifiable(_messages));
    }
    return created;
  }

  @override
  Stream<List<ChatMessage>> watchMessages({
    Duration interval = const Duration(seconds: 1),
  }) {
    late final StreamController<List<ChatMessage>> subController;
    StreamSubscription<List<ChatMessage>>? innerSub;

    subController = StreamController<List<ChatMessage>>(
      onListen: () {
        subController.add(List<ChatMessage>.unmodifiable(_messages));
        innerSub = _messagesController.stream.listen(
          subController.add,
          onError: subController.addError,
        );
      },
      onCancel: () {
        innerSub?.cancel();
      },
    );

    return subController.stream;
  }

  @override
  Future<Map<String, String>> fetchUserNames() async {
    return Map<String, String>.unmodifiable(_userNames);
  }

  @override
  Future<void> updateUserName(String userId, String displayName) async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return;
    _userNames[userId] = trimmed;
    if (!_usersController.isClosed) {
      _usersController.add(Map<String, String>.unmodifiable(_userNames));
    }
  }

  @override
  Stream<Map<String, String>> watchUserNames({
    Duration interval = const Duration(seconds: 1),
  }) {
    late final StreamController<Map<String, String>> subController;
    StreamSubscription<Map<String, String>>? innerSub;

    subController = StreamController<Map<String, String>>(
      onListen: () {
        subController.add(Map<String, String>.unmodifiable(_userNames));
        innerSub = _usersController.stream.listen(
          subController.add,
          onError: subController.addError,
        );
      },
      onCancel: () {
        innerSub?.cancel();
      },
    );

    return subController.stream;
  }

  @override
  void dispose() {
    _messagesController.close();
    _usersController.close();
  }
}
