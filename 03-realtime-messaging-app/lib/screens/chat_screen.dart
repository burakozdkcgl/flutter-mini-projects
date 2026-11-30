import 'dart:async';

import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../services/messaging_service.dart';
import '../theme/app_theme.dart';
import '../widgets/message_bubble.dart';
import '../widgets/paw_wallpaper.dart';

/// Real-time 2-person chat screen backed by a [MessagingService].
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.service,
    required this.initialUserId,
  });

  final MessagingService service;
  final String initialUserId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late String _currentUserId;
  late final TextEditingController _messageController;
  late final ScrollController _scrollController;

  StreamSubscription<List<ChatMessage>>? _messagesSub;
  StreamSubscription<Map<String, String>>? _usersSub;
  List<ChatMessage> _messages = const [];
  Map<String, String> _userNames = const {
    'user1': 'Pamuk',
    'user2': 'Tarçın',
  };
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _currentUserId = widget.initialUserId;
    _messageController = TextEditingController();
    _scrollController = ScrollController();

    _startListening();
  }

  void _startListening() {
    _messagesSub?.cancel();
    _messagesSub = widget.service.watchMessages().listen(
      (messages) {
        if (!mounted) return;
        final shouldScroll = messages.length > _messages.length;
        setState(() {
          _messages = messages;
        });
        if (shouldScroll) {
          _scrollToBottom();
        }
      },
      onError: (_) {},
    );

    _usersSub?.cancel();
    _usersSub = widget.service.watchUserNames().listen((names) {
      if (!mounted) return;
      setState(() {
        _userNames = names;
      });
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  String _nameFor(String userId) {
    final stored = _userNames[userId];
    if (stored != null && stored.isNotEmpty) return stored;
    return userId == 'user1' ? 'Pamuk' : 'Tarçın';
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      final sent = await widget.service.sendMessage(
        senderId: _currentUserId,
        text: text,
      );
      if (!mounted) return;
      _messageController.clear();
      setState(() {
        if (!_messages.any((m) => m.id == sent.id)) {
          _messages = [..._messages, sent];
        }
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _quickSwitchUser() {
    setState(() {
      _currentUserId = _currentUserId == 'user1' ? 'user2' : 'user1';
    });
  }

  @override
  void dispose() {
    _messagesSub?.cancel();
    _usersSub?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userAccent =
        _currentUserId == 'user1' ? AppTheme.catAccent : AppTheme.dogAccent;
    final activeName = _nameFor(_currentUserId);
    final otherUserId = _currentUserId == 'user1' ? 'user2' : 'user1';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: userAccent.withValues(alpha: 0.16),
              child: Text(
                _currentUserId == 'user1' ? '🐱' : '🐶',
                style: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                activeName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Switch to ${_nameFor(otherUserId)}',
            icon: const Icon(Icons.swap_horiz_rounded),
            onPressed: _quickSwitchUser,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PawWallpaper(
              child: _messages.isEmpty
                  ? const _EmptyChatState()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        return MessageBubble(
                          message: msg,
                          senderName: _nameFor(msg.senderId),
                          isMe: msg.senderId == _currentUserId,
                          outgoingColor: userAccent,
                        );
                      },
                    ),
            ),
          ),
          _MessageInputBar(
            controller: _messageController,
            accentColor: userAccent,
            isSending: _isSending,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }
}

class _EmptyChatState extends StatelessWidget {
  const _EmptyChatState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.mark_chat_unread_outlined,
              size: 48,
              color: AppTheme.textSecondary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            Text(
              'No messages yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Send a message below to start the conversation.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageInputBar extends StatelessWidget {
  const _MessageInputBar({
    required this.controller,
    required this.accentColor,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final Color accentColor;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(color: AppTheme.border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Type a message...',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: isSending ? null : onSend,
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: AppTheme.foregroundOn(accentColor),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: isSending
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.foregroundOn(accentColor),
                        ),
                      )
                    : const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Send',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.send_rounded, size: 18),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
