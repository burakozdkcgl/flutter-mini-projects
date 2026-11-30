import 'package:flutter/material.dart';

import 'config/firebase_config.dart';
import 'screens/identity_screen.dart';
import 'services/firebase_messaging_service.dart';
import 'services/in_memory_messaging_service.dart';
import 'services/messaging_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RealtimeMessagingApp());
}

/// Root widget for the Assignment 3 Realtime Messaging App.
///
/// Automatically uses [InMemoryMessagingService] when [FirebaseConfig] still
/// contains the placeholder URL, and switches to [FirebaseMessagingService]
/// once a Firebase Realtime Database URL is configured.
class RealtimeMessagingApp extends StatefulWidget {
  const RealtimeMessagingApp({
    super.key,
    this.messagingService,
  });

  /// Optional injected [MessagingService] (useful for testing or swapping backends).
  final MessagingService? messagingService;

  @override
  State<RealtimeMessagingApp> createState() => _RealtimeMessagingAppState();
}

class _RealtimeMessagingAppState extends State<RealtimeMessagingApp> {
  late final MessagingService _service;
  late final bool _ownsService;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.messagingService == null;
    _service = widget.messagingService ??
        (FirebaseConfig.isPlaceholder
            ? InMemoryMessagingService()
            : FirebaseMessagingService());
  }

  @override
  void dispose() {
    if (_ownsService) {
      _service.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Realtime Chat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: IdentityScreen(service: _service),
    );
  }
}
