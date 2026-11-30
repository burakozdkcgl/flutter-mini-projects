import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/firebase_config.dart';
import '../models/chat_message.dart';
import 'messaging_service.dart';

/// Exception thrown when Firebase Realtime Database REST calls fail.
class MessagingException implements Exception {
  const MessagingException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      statusCode != null ? 'MessagingException($statusCode): $message' : message;
}

/// Zero-setup Firebase Realtime Database client using the REST API.
///
/// Stores messages under `<DATABASE_URL>/messages.json` (keyed by `senderId`)
/// and user display names separately under `<DATABASE_URL>/users.json`.
class FirebaseMessagingService implements MessagingService {
  FirebaseMessagingService({
    String? databaseUrl,
    bool? isConfigured,
    http.Client? client,
  })  : _baseUrl = _normalizeUrl(databaseUrl ?? FirebaseConfig.normalizedBaseUrl),
        _isConfigured = isConfigured ?? !FirebaseConfig.isPlaceholder,
        _client = client ?? http.Client(),
        _ownsClient = client == null;

  final String _baseUrl;
  final bool _isConfigured;
  final http.Client _client;
  final bool _ownsClient;

  bool get isConfigured => _isConfigured;

  @override
  bool get isRemote => true;

  Uri get _messagesUri => Uri.parse('$_baseUrl/messages.json');
  Uri get _usersUri => Uri.parse('$_baseUrl/users.json');
  Uri _userUri(String userId) => Uri.parse('$_baseUrl/users/$userId.json');

  static String _normalizeUrl(String url) {
    final trimmed = url.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  @override
  Future<List<ChatMessage>> fetchMessages() async {
    if (!_isConfigured) return const [];

    try {
      final response = await _client
          .get(_messagesUri)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw MessagingException(
          'Failed to load messages (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      final body = response.body.trim();
      if (body.isEmpty || body == 'null') return const [];

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return const [];

      final messages = <ChatMessage>[];
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          messages.add(ChatMessage.fromJson(entry.key, value));
        }
      }

      messages.sort((a, b) {
        final timeCmp = a.timestamp.compareTo(b.timestamp);
        return timeCmp != 0 ? timeCmp : a.id.compareTo(b.id);
      });

      return messages;
    } on MessagingException {
      rethrow;
    } catch (e) {
      throw MessagingException('Unable to reach Firebase: $e');
    }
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
    if (!_isConfigured) {
      throw const MessagingException(
        'Firebase Database URL is not configured. Update lib/config/firebase_config.dart.',
      );
    }

    final draft = ChatMessage(
      id: '',
      senderId: senderId,
      text: trimmed,
      timestamp: DateTime.now(),
    );

    try {
      final response = await _client
          .post(
            _messagesUri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(draft.toJson()),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw MessagingException(
          'Failed to send message (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      String assignedId = DateTime.now().microsecondsSinceEpoch.toString();
      if (response.body.trim().isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['name'] is String) {
          assignedId = decoded['name'] as String;
        }
      }

      return ChatMessage(
        id: assignedId,
        senderId: draft.senderId,
        text: draft.text,
        timestamp: draft.timestamp,
      );
    } on MessagingException {
      rethrow;
    } catch (e) {
      throw MessagingException('Unable to send message: $e');
    }
  }

  @override
  Stream<List<ChatMessage>> watchMessages({
    Duration interval = const Duration(seconds: 1),
  }) {
    return _pollStream(fetchMessages, interval);
  }

  @override
  Future<Map<String, String>> fetchUserNames() async {
    if (!_isConfigured) {
      return const {'user1': 'User 1', 'user2': 'User 2'};
    }

    try {
      final response =
          await _client.get(_usersUri).timeout(const Duration(seconds: 8));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const {'user1': 'User 1', 'user2': 'User 2'};
      }

      final body = response.body.trim();
      if (body.isEmpty || body == 'null') {
        return const {'user1': 'User 1', 'user2': 'User 2'};
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        return const {'user1': 'User 1', 'user2': 'User 2'};
      }

      final result = <String, String>{'user1': 'User 1', 'user2': 'User 2'};
      for (final entry in decoded.entries) {
        if (entry.value is String && (entry.value as String).trim().isNotEmpty) {
          result[entry.key] = (entry.value as String).trim();
        }
      }
      return result;
    } catch (_) {
      return const {'user1': 'User 1', 'user2': 'User 2'};
    }
  }

  @override
  Future<void> updateUserName(String userId, String displayName) async {
    final trimmed = displayName.trim();
    if (!_isConfigured || trimmed.isEmpty) return;

    await _client
        .put(
          _userUri(userId),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(trimmed),
        )
        .timeout(const Duration(seconds: 8));
  }

  @override
  Stream<Map<String, String>> watchUserNames({
    Duration interval = const Duration(seconds: 1),
  }) {
    return _pollStream(fetchUserNames, interval);
  }

  Stream<T> _pollStream<T>(Future<T> Function() fetcher, Duration interval) {
    late final StreamController<T> controller;
    Timer? timer;
    var isFetching = false;

    Future<void> poll() async {
      if (isFetching || controller.isClosed) return;
      isFetching = true;
      try {
        final data = await fetcher();
        if (!controller.isClosed) {
          controller.add(data);
        }
      } catch (e, st) {
        if (!controller.isClosed) {
          controller.addError(e, st);
        }
      } finally {
        isFetching = false;
      }
    }

    controller = StreamController<T>(
      onListen: () {
        poll();
        timer = Timer.periodic(interval, (_) => poll());
      },
      onCancel: () {
        timer?.cancel();
        timer = null;
      },
    );

    return controller.stream;
  }

  @override
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
