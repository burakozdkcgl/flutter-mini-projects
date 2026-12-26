import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Classic red-and-white striped supermarket awning banner.
class MarketAwning extends StatelessWidget {
  final Widget child;

  const MarketAwning({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.awningRed,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SafeArea(
            bottom: false,
            child: child,
          ),
          const SizedBox(
            height: 16,
            width: double.infinity,
            child: CustomPaint(
              painter: _AwningStripesPainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class _AwningStripesPainter extends CustomPainter {
  const _AwningStripesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const stripeWidth = 24.0;
    final redPaint = Paint()..color = AppTheme.awningRed;
    final whitePaint = Paint()..color = const Color(0xFFFFFDF9);

    final count = (size.width / stripeWidth).ceil() + 1;
    for (var i = 0; i < count; i++) {
      final left = i * stripeWidth;
      final rect = Rect.fromLTWH(left, 0, stripeWidth, size.height - 6);
      canvas.drawRect(rect, i.isEven ? redPaint : whitePaint);

      final scallopCenter = Offset(left + stripeWidth / 2, size.height - 6);
      canvas.drawCircle(
        scallopCenter,
        stripeWidth / 2,
        i.isEven ? redPaint : whitePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
