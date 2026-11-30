import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../services/messaging_service.dart';
import '../theme/app_theme.dart';
import '../widgets/setup_banner.dart';
import 'chat_screen.dart';

/// Entry screen where the user picks a chat participant (User 1 or User 2)
/// and optionally customizes their display name before entering the chat.
class IdentityScreen extends StatefulWidget {
  const IdentityScreen({
    super.key,
    required this.service,
  });

  final MessagingService service;

  static const List<ChatUser> defaultParticipants = [
    ChatUser(id: 'user1', displayName: 'User 1', roleLabel: 'Participant 1'),
    ChatUser(id: 'user2', displayName: 'User 2', roleLabel: 'Participant 2'),
  ];

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  int _selectedIndex = 0;
  late final TextEditingController _nameController;
  Map<String, String> _userNames = const {
    'user1': 'User 1',
    'user2': 'User 2',
  };

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _loadUserNames();
  }

  Future<void> _loadUserNames() async {
    final names = await widget.service.fetchUserNames();
    if (!mounted) return;
    setState(() {
      _userNames = names;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  ChatUser get _selectedBaseUser =>
      IdentityScreen.defaultParticipants[_selectedIndex];

  String _currentNameFor(ChatUser user) =>
      _userNames[user.id] ?? user.displayName;

  Future<void> _enterChat() async {
    final customName = _nameController.text.trim();
    final chosenName =
        customName.isEmpty ? _currentNameFor(_selectedBaseUser) : customName;

    if (customName.isNotEmpty) {
      await widget.service.updateUserName(_selectedBaseUser.id, chosenName);
      if (mounted) {
        setState(() {
          _userNames = {..._userNames, _selectedBaseUser.id: chosenName};
        });
      }
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          service: widget.service,
          initialUserId: _selectedBaseUser.id,
        ),
      ),
    );
    _nameController.clear();
    _loadUserNames();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Realtime Chat',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.service.isRemote) ...[
                    const SetupBanner(),
                    const SizedBox(height: 12),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.forum_rounded,
                                size: 24,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Choose Your Identity',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Select a participant or set a display name to start chatting.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              for (var i = 0;
                                  i < IdentityScreen.defaultParticipants.length;
                                  i++) ...[
                                if (i > 0) const SizedBox(width: 12),
                                Expanded(
                                  child: _ParticipantCard(
                                    user: IdentityScreen.defaultParticipants[i]
                                        .copyWith(
                                      displayName: _currentNameFor(
                                        IdentityScreen.defaultParticipants[i],
                                      ),
                                    ),
                                    accentColor: i == 0
                                        ? AppTheme.user1Accent
                                        : AppTheme.user2Accent,
                                    selected: _selectedIndex == i,
                                    onTap: () {
                                      setState(() => _selectedIndex = i);
                                    },
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _nameController,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _enterChat(),
                            decoration: InputDecoration(
                              labelText: 'Display Name (optional)',
                              hintText:
                                  'Current: ${_currentNameFor(_selectedBaseUser)}',
                              prefixIcon:
                                  const Icon(Icons.badge_outlined, size: 20),
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _enterChat,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.chat_bubble_outline_rounded),
                            label: const Text(
                              'Enter Chat',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ParticipantCard extends StatelessWidget {
  const _ParticipantCard({
    required this.user,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final ChatUser user;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accentColor : AppTheme.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
              child: Text(
                user.id == 'user1' ? 'U1' : 'U2',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              user.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              user.roleLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
