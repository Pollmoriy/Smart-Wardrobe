import 'dart:math';
import 'package:flutter/material.dart';

/// A decorative scalloped "lace" trim strip — a row of touching semicircle
/// bumps, used as a transition edge between colored sections.
class LaceTrim extends StatelessWidget {
  final double bumpSize;
  final Color color;

  const LaceTrim({super.key, this.bumpSize = 14, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: bumpSize,
      width: double.infinity,
      child: CustomPaint(
        painter: _LacePainter(bumpSize: bumpSize, color: color),
      ),
    );
  }
}

class _LacePainter extends CustomPainter {
  final double bumpSize;
  final Color color;

  _LacePainter({required this.bumpSize, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final count = (size.width / bumpSize).ceil();
    final actualBump = size.width / count;

    for (var i = 0; i < count; i++) {
      final cx = actualBump * i + actualBump / 2;
      canvas.drawCircle(Offset(cx, 2), actualBump / 2, shadowPaint);
      canvas.drawCircle(Offset(cx, 0), actualBump / 2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LacePainter oldDelegate) =>
      oldDelegate.bumpSize != bumpSize || oldDelegate.color != color;
}

/// A dashed decorative ring, used as a playful backdrop behind icons/logos.
class DashedRing extends StatelessWidget {
  final double size;
  final Color color;

  const DashedRing({super.key, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _DashedRingPainter(color: color)),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  final Color color;

  _DashedRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3);
    const dashCount = 22;
    const sweep = (2 * pi / dashCount) * 0.55;

    for (var i = 0; i < dashCount; i++) {
      final start = (2 * pi / dashCount) * i;
      canvas.drawArc(rect, start, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter oldDelegate) => false;
}