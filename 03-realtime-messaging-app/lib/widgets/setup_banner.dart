import 'package:flutter/material.dart';

/// Compact banner shown when running in local demo mode without Firebase.
class SetupBanner extends StatelessWidget {
  const SetupBanner({super.key, this.compact = false});

  final bool compact;

  void _showSetupDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Configure Firebase Realtime Database'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This app connects to Firebase Realtime Database via REST—no '
                'Firebase CLI or native config files are required.',
              ),
              SizedBox(height: 12),
              Text(
                '1. Open the Firebase Console and create a Realtime Database '
                '(Test Mode for quick demo).\n'
                '2. Copy your database URL (e.g. https://my-app-default-rtdb.firebaseio.com).\n'
                '3. Open lib/config/firebase_config.dart and replace databaseUrl.\n'
                '4. Hot restart the app to start live syncing.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFFFFFBEB);
    const borderColor = Color(0xFFFDE68A);
    const iconColor = Color(0xFFD97706);
    const textColor = Color(0xFF92400E);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: compact ? BorderRadius.zero : BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: iconColor, size: 17),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Local demo mode — add Firebase URL for live sync.',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: () => _showSetupDialog(context),
            style: TextButton.styleFrom(
              foregroundColor: iconColor,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Guide',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
