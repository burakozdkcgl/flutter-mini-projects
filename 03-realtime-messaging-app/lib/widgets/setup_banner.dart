import 'package:flutter/material.dart';

/// Compact banner shown when running in local demo mode without Firebase.
class SetupBanner extends StatelessWidget {
  const SetupBanner({super.key, this.compact = false});

  final bool compact;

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
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: iconColor, size: 17),
          SizedBox(width: 8),
          Expanded(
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
        ],
      ),
    );
  }
}
