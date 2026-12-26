import 'package:flutter/material.dart';

/// Draws deterministic vertical barcode stripes from a [barcode] string.
class BarcodeStripes extends StatelessWidget {
  final String barcode;
  final double height;
  final Color? color;

  const BarcodeStripes({
    super.key,
    required this.barcode,
    this.height = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final stripeColor =
        color ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.78);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarcodePainter(barcode: barcode, color: stripeColor),
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  final String barcode;
  final Color color;

  _BarcodePainter({required this.barcode, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final units = <int>[];
    final source = barcode.isEmpty ? '000000' : barcode;

    for (var i = 0; i < source.length; i++) {
      final code = source.codeUnitAt(i);
      units.add((code % 3) + 1);
      units.add(((code ~/ 3) % 2) + 1);
    }

    final totalUnits = units.fold<int>(0, (sum, u) => sum + u);
    if (totalUnits == 0) return;

    final unitWidth = (size.width / totalUnits).clamp(1.2, 4.0);
    var x = 0.0;

    for (var i = 0; i < units.length && x < size.width; i++) {
      final barWidth = units[i] * unitWidth;
      if (i.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(x, 0, barWidth.clamp(1.0, size.width - x), size.height),
          paint,
        );
      }
      x += barWidth;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) {
    return oldDelegate.barcode != barcode || oldDelegate.color != color;
  }
}
