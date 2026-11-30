import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Subtle tiled paw-print wallpaper for the chat background.
class PawWallpaper extends StatelessWidget {
  const PawWallpaper({
    super.key,
    required this.child,
    this.pawColor,
  });

  final Widget child;
  final Color? pawColor;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _PawPatternPainter(
              pawColor: pawColor ?? AppTheme.dogAccent.withValues(alpha: 0.06),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _PawPatternPainter extends CustomPainter {
  const _PawPatternPainter({required this.pawColor});

  final Color pawColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = pawColor
      ..style = PaintingStyle.fill;

    const stepX = 76.0;
    const stepY = 72.0;

    var row = 0;
    for (var y = 24.0; y < size.height + stepY; y += stepY) {
      final offsetX = (row.isOdd ? stepX / 2 : 0.0);
      for (var x = 20.0 + offsetX; x < size.width + stepX; x += stepX) {
        final angle = ((row + (x ~/ stepX)) % 2 == 0) ? -0.22 : 0.22;
        _drawPaw(canvas, Offset(x, y), 11.0, angle, paint);
      }
      row++;
    }
  }

  void _drawPaw(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    // Main pad
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, radius * 0.25),
        width: radius * 1.15,
        height: radius * 0.9,
      ),
      paint,
    );

    // Four toe beans
    const toeAngles = [-0.85, -0.3, 0.3, 0.85];
    for (final t in toeAngles) {
      final dx = math.sin(t) * radius * 0.82;
      final dy = -math.cos(t) * radius * 0.72;
      canvas.drawCircle(Offset(dx, dy), radius * 0.23, paint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PawPatternPainter oldDelegate) =>
      oldDelegate.pawColor != pawColor;
}
