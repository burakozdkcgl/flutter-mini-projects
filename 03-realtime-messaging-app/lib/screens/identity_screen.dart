import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../services/messaging_service.dart';
import '../theme/app_theme.dart';
import '../widgets/paw_wallpaper.dart';
import '../widgets/setup_banner.dart';
import 'chat_screen.dart';

enum _RemoteStatus { checking, live, offline }

/// Entry screen with a diagonal split character selector (Pamuk top-left,
/// Tarçın bottom-right) and a bottom dock for display name + Enter Chat.
class IdentityScreen extends StatefulWidget {
  const IdentityScreen({
    super.key,
    required this.service,
  });

  final MessagingService service;

  static const List<ChatUser> defaultParticipants = [
    ChatUser(id: 'user1', displayName: 'Pamuk'),
    ChatUser(id: 'user2', displayName: 'Tarçın'),
  ];

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  int? _selectedIndex;
  late final TextEditingController _nameController;
  Map<String, String> _userNames = const {
    'user1': 'Pamuk',
    'user2': 'Tarçın',
  };
  _RemoteStatus _remoteStatus = _RemoteStatus.checking;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    if (widget.service.isRemote && mounted) {
      setState(() => _remoteStatus = _RemoteStatus.checking);
    }
    try {
      final names = await widget.service.fetchUserNames();
      if (widget.service.isRemote) {
        await widget.service.fetchMessages();
      }
      if (!mounted) return;
      setState(() {
        _userNames = names;
        _remoteStatus = _RemoteStatus.live;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _remoteStatus = _RemoteStatus.offline;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  ChatUser? get _selectedBaseUser => _selectedIndex == null
      ? null
      : IdentityScreen.defaultParticipants[_selectedIndex!];

  String _currentNameFor(ChatUser user) =>
      _userNames[user.id] ?? user.displayName;

  void _toggleSelection(int index) {
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  Future<void> _enterChat() async {
    final selected = _selectedBaseUser;
    if (selected == null) return;

    final customName = _nameController.text.trim();
    final chosenName =
        customName.isEmpty ? _currentNameFor(selected) : customName;

    if (customName.isNotEmpty) {
      await widget.service.updateUserName(selected.id, chosenName);
      if (mounted) {
        setState(() {
          _userNames = {..._userNames, selected.id: chosenName};
        });
      }
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          service: widget.service,
          initialUserId: selected.id,
        ),
      ),
    );
    _nameController.clear();
    _loadInitialState();
  }

  @override
  Widget build(BuildContext context) {
    final selectedAccent = switch (_selectedIndex) {
      0 => AppTheme.catAccent,
      1 => AppTheme.dogAccent,
      _ => AppTheme.textSecondary,
    };
    final pamukName = _currentNameFor(IdentityScreen.defaultParticipants[0]);
    final tarcinName = _currentNameFor(IdentityScreen.defaultParticipants[1]);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Realtime Chat',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          if (!widget.service.isRemote)
            const SetupBanner(compact: true)
          else
            _RemoteStatusBanner(
              status: _remoteStatus,
              onRetry: _loadInitialState,
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    final pos = details.localPosition;
                    final isTopLeft = (pos.dx / w) + (pos.dy / h) < 1.0;
                    _toggleSelection(isTopLeft ? 0 : 1);
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Top-left half: Pamuk (Cat)
                      ClipPath(
                        clipper: const _DiagonalClipper(topLeft: true),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          color: _selectedIndex == 0
                              ? const Color(0xFFFEF08A)
                              : _selectedIndex == 1
                                  ? const Color(0xFFFEFCE8)
                                  : const Color(0xFFFEF9C3),
                          child: PawWallpaper(
                            pawColor: AppTheme.catAccent.withValues(
                              alpha: _selectedIndex == 1 ? 0.08 : 0.16,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                      // Bottom-right half: Tarçın (Dog)
                      ClipPath(
                        clipper: const _DiagonalClipper(topLeft: false),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          color: _selectedIndex == 1
                              ? const Color(0xFFFED7AA)
                              : _selectedIndex == 0
                                  ? const Color(0xFFFFF7ED)
                                  : const Color(0xFFFFEDD5),
                          child: PawWallpaper(
                            pawColor: AppTheme.dogAccent.withValues(
                              alpha: _selectedIndex == 0 ? 0.07 : 0.14,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                      // Crisp diagonal divider line
                      CustomPaint(
                        painter: const _DiagonalDividerPainter(),
                        child: const SizedBox.expand(),
                      ),
                      // Pamuk in top-left quadrant (no white frame)
                      Align(
                        alignment: const Alignment(-0.52, -0.45),
                        child: _CharacterSpotlight(
                          emoji: '🐱',
                          name: pamukName,
                          accentColor: AppTheme.catAccent,
                          selected: _selectedIndex == 0,
                          dimmed: _selectedIndex == 1,
                          onTap: () => _toggleSelection(0),
                        ),
                      ),
                      // Tarçın in bottom-right quadrant (no white frame)
                      Align(
                        alignment: const Alignment(0.52, 0.45),
                        child: _CharacterSpotlight(
                          emoji: '🐶',
                          name: tarcinName,
                          accentColor: AppTheme.dogAccent,
                          selected: _selectedIndex == 1,
                          dimmed: _selectedIndex == 0,
                          onTap: () => _toggleSelection(1),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // Bottom dock: Display name + Enter Chat button
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              border: const Border(top: BorderSide(color: AppTheme.border)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _nameController,
                          enabled: _selectedBaseUser != null,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _enterChat(),
                          decoration: InputDecoration(
                            labelText: 'Display Name (optional)',
                            hintText: _selectedBaseUser == null
                                ? 'Select Pamuk or Tarçın above'
                                : 'Current: ${_currentNameFor(_selectedBaseUser!)}',
                            prefixIcon:
                                const Icon(Icons.badge_outlined, size: 20),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed:
                              _selectedBaseUser == null ? null : _enterChat,
                          style: FilledButton.styleFrom(
                            backgroundColor: selectedAccent,
                            foregroundColor:
                                AppTheme.foregroundOn(selectedAccent),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.pets_rounded),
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoteStatusBanner extends StatelessWidget {
  const _RemoteStatusBanner({
    required this.status,
    required this.onRetry,
  });

  final _RemoteStatus status;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (label, bgColor, borderColor, accentColor, icon) = switch (status) {
      _RemoteStatus.checking => (
          'Connecting to Firebase...',
          const Color(0xFFEFF6FF),
          const Color(0xFFBFDBFE),
          const Color(0xFF2563EB),
          Icons.sync_rounded,
        ),
      _RemoteStatus.live => (
          'Live — connected to Firebase.',
          const Color(0xFFECFDF5),
          const Color(0xFFA7F3D0),
          const Color(0xFF059669),
          Icons.cloud_done_outlined,
        ),
      _RemoteStatus.offline => (
          'Offline — unable to reach Firebase.',
          const Color(0xFFFEF2F2),
          const Color(0xFFFECACA),
          const Color(0xFFDC2626),
          Icons.cloud_off_rounded,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          Icon(icon, color: accentColor, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accentColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (status == _RemoteStatus.offline)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: accentColor,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Retry',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

class _DiagonalClipper extends CustomClipper<Path> {
  const _DiagonalClipper({required this.topLeft});

  final bool topLeft;

  @override
  Path getClip(Size size) {
    final path = Path();
    if (topLeft) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(0, size.height)
        ..close();
    } else {
      path
        ..moveTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _DiagonalClipper oldClipper) =>
      oldClipper.topLeft != topLeft;
}

class _DiagonalDividerPainter extends CustomPainter {
  const _DiagonalDividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(size.width, 0),
      Offset(0, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CharacterSpotlight extends StatelessWidget {
  const _CharacterSpotlight({
    required this.emoji,
    required this.name,
    required this.accentColor,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final String emoji;
  final String name;
  final Color accentColor;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: dimmed ? 0.5 : 1.0,
        duration: const Duration(milliseconds: 180),
        child: AnimatedScale(
          scale: selected ? 1.1 : 0.96,
          duration: const Duration(milliseconds: 180),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? accentColor.withValues(alpha: 0.22)
                      : accentColor.withValues(alpha: 0.10),
                  border: selected
                      ? Border.all(color: accentColor, width: 3)
                      : null,
                ),
                child: Text(
                  emoji,
                  style: const TextStyle(fontSize: 64, height: 1.05),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: selected
                      ? accentColor
                      : Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppTheme.foregroundOn(accentColor)
                        : AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
