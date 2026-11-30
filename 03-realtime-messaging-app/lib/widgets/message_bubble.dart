import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../theme/app_theme.dart';

/// Chat bubble displaying sender name, message text, and formatted timestamp.
///
/// Outgoing messages ([isMe] == true) align right with an accent fill;
/// incoming messages align left with a neutral surface fill.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.senderName,
    required this.isMe,
    this.outgoingColor,
  });

  final ChatMessage message;
  final String senderName;
  final bool isMe;
  final Color? outgoingColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final bubbleColor = isMe
        ? (outgoingColor ?? theme.colorScheme.primary)
        : AppTheme.bubbleIncoming;
    final textColor =
        isMe ? AppTheme.foregroundOn(bubbleColor) : AppTheme.textPrimary;
    final metaColor = isMe
        ? AppTheme.foregroundOn(bubbleColor).withValues(alpha: 0.78)
        : AppTheme.textSecondary;

    final borderRadius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(isMe ? 18 : 4),
      bottomRight: Radius.circular(isMe ? 4 : 18),
    );

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: borderRadius,
            border: isMe ? null : Border.all(color: AppTheme.border, width: 1),
          ),
          child: Column(
            crossAxisAlignment:
                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                senderName,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: metaColor,
                  letterSpacing: 0.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                message.text,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message.formattedTime,
                style: TextStyle(
                  fontSize: 11,
                  color: metaColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
