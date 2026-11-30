import 'dart:async';

import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../services/messaging_service.dart';
import '../theme/app_theme.dart';
import '../widgets/message_bubble.dart';
import '../widgets/setup_banner.dart';

enum _SyncState { syncing, live, local, offline }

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
    'user1': 'User 1',
    'user2': 'User 2',
  };
  _SyncState _syncState = _SyncState.syncing;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _currentUserId = widget.initialUserId;
    _messageController = TextEditingController();
    _scrollController = ScrollController();

    _syncState =
        widget.service.isRemote ? _SyncState.syncing : _SyncState.local;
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
          _syncState =
              widget.service.isRemote ? _SyncState.live : _SyncState.local;
        });
        if (shouldScroll) {
          _scrollToBottom();
        }
      },
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _syncState = _SyncState.offline;
        });
      },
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
    return userId == 'user1' ? 'User 1' : 'User 2';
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
        _syncState =
            widget.service.isRemote ? _SyncState.live : _SyncState.local;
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
        _currentUserId == 'user1' ? AppTheme.user1Accent : AppTheme.user2Accent;
    final activeName = _nameFor(_currentUserId);
    final roleLabel =
        _currentUserId == 'user1' ? 'Participant 1' : 'Participant 2';
    final otherUserId = _currentUserId == 'user1' ? 'user2' : 'user1';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: userAccent,
              foregroundColor: Colors.white,
              child: Text(
                _currentUserId == 'user1' ? 'U1' : 'U2',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    activeName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    roleLabel,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          _SyncStatusChip(state: _syncState),
          PopupMenuButton<String>(
            tooltip: 'Switch user',
            icon: const Icon(Icons.swap_horiz_rounded),
            onSelected: (value) {
              if (value == 'swap') {
                _quickSwitchUser();
              } else if (value == 'identity') {
                Navigator.of(context).pop();
              }
            },
            itemBuilder: (context) {
              return [
                PopupMenuItem(
                  value: 'swap',
                  child: Row(
                    children: [
                      const Icon(Icons.switch_account_rounded, size: 19),
                      const SizedBox(width: 10),
                      Text('Switch to ${_nameFor(otherUserId)}'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'identity',
                  child: Row(
                    children: [
                      Icon(Icons.edit_rounded, size: 19),
                      SizedBox(width: 10),
                      Text('Change Name / Identity'),
                    ],
                  ),
                ),
              ];
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          if (!widget.service.isRemote) const SetupBanner(compact: true),
          Expanded(
            child: _messages.isEmpty
                ? _EmptyChatState(isRemote: widget.service.isRemote)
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
                      );
                    },
                  ),
          ),
          _MessageInputBar(
            controller: _messageController,
            isSending: _isSending,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }
}

class _SyncStatusChip extends StatelessWidget {
  const _SyncStatusChip({required this.state});

  final _SyncState state;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (state) {
      _SyncState.live => ('Live', const Color(0xFF10B981)),
      _SyncState.syncing => ('Syncing', const Color(0xFF3B82F6)),
      _SyncState.local => ('Local', const Color(0xFFF59E0B)),
      _SyncState.offline => ('Offline', const Color(0xFFEF4444)),
    };

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChatState extends StatelessWidget {
  const _EmptyChatState({required this.isRemote});

  final bool isRemote;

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
              isRemote
                  ? 'Send a message below to start the conversation.'
                  : 'Send a message below or switch users to test locally.',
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
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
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
