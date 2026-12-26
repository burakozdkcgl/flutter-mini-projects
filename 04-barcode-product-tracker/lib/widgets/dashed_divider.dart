import 'package:flutter/material.dart';

/// Draws a receipt-style dashed horizontal divider.
class DashedDivider extends StatelessWidget {
  final double height;
  final Color? color;

  const DashedDivider({super.key, this.height = 16, this.color});

  @override
  Widget build(BuildContext context) {
    final lineColor =
        color ?? Theme.of(context).colorScheme.outlineVariant;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashedLinePainter(color: lineColor),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    final y = size.height / 2;
    var x = 0.0;

    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dashWidth).clamp(0.0, size.width), y),
        paint,
      );
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
