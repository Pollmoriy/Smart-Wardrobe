import 'package:flutter/material.dart';
import 'package:mm/core/theme/app_theme.dart';

class BowNavItem {
  final IconData icon;
  final String label;
  const BowNavItem({required this.icon, required this.label});
}

class BowBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<BowNavItem> items;

  const BowBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / items.length;

            return SizedBox(
              height: 88,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Bar background
                  Positioned.fill(
                    top: 16,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.inkColor,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.inkColor.withValues(alpha: 0.25),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                    ),
                  ),

                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    left: itemWidth * currentIndex + itemWidth / 2 - _Bow.width / 2,
                    top: -5,
                    child: const _Bow(),
                  ),

                  // Icons row
                  Positioned.fill(
                    top: 16,
                    child: Row(
                      children: List.generate(items.length, (index) {
                        final selected = index == currentIndex;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onTap(index),
                            child: AnimatedScale(
                              duration: const Duration(milliseconds: 250),
                              scale: selected ? 1.15 : 1.0,
                              curve: Curves.easeOutBack,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    items[index].icon,
                                    color: selected
                                        ? AppTheme.highlightColor
                                        : Colors.white.withValues(alpha: 0.55),
                                    size: 24,
                                  ),
                                  const SizedBox(height: 4),
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 250),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.45),
                                    ),
                                    child: Text(items[index].label),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The app's signature nav detail — a smooth vector bow with ribbon tails.
class _Bow extends StatelessWidget {
  const _Bow();

  static const double width = 40;
  static const double height = 34;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _BowPainter()),
    );
  }
}

class _BowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final loopPaint = Paint()..color = AppTheme.highlightColor;
    final shadePaint = Paint()
      ..color = AppTheme.primaryColor.withValues(alpha: 0.55);
    final knotPaint = Paint()..color = AppTheme.secondaryColor;

    final cx = size.width / 2;
    const loopH = 22.0;
    const cy = loopH / 2;

    // Left loop (petal shape via two cubic curves)
    final left = Path()
      ..moveTo(cx, cy)
      ..cubicTo(cx - 8, cy - 12, cx - 20, cy - 8, cx - 18, cy)
      ..cubicTo(cx - 20, cy + 8, cx - 8, cy + 12, cx, cy)
      ..close();

    // Right loop (mirrored)
    final right = Path()
      ..moveTo(cx, cy)
      ..cubicTo(cx + 8, cy - 12, cx + 20, cy - 8, cx + 18, cy)
      ..cubicTo(cx + 20, cy + 8, cx + 8, cy + 12, cx, cy)
      ..close();

    canvas.drawPath(left, loopPaint);
    canvas.drawPath(right, loopPaint);

    // Subtle inner shading near the knot for depth
    final leftShade = Path()
      ..moveTo(cx, cy)
      ..cubicTo(cx - 4, cy - 6, cx - 10, cy - 4, cx - 9, cy)
      ..cubicTo(cx - 10, cy + 4, cx - 4, cy + 6, cx, cy)
      ..close();
    final rightShade = Path()
      ..moveTo(cx, cy)
      ..cubicTo(cx + 4, cy - 6, cx + 10, cy - 4, cx + 9, cy)
      ..cubicTo(cx + 10, cy + 4, cx + 4, cy + 6, cx, cy)
      ..close();
    canvas.drawPath(leftShade, shadePaint);
    canvas.drawPath(rightShade, shadePaint);

    const tailTop = loopH - 2;
    const tailWidth = 6.0;
    const gap = 2.5;

    Path tail(double xCenter) {
      final l = xCenter - tailWidth / 2;
      final r = xCenter + tailWidth / 2;
      return Path()
        ..moveTo(l, tailTop)
        ..lineTo(r, tailTop)
        ..lineTo(r, size.height - 6)
        ..lineTo(xCenter, size.height)
        ..lineTo(l, size.height - 6)
        ..close();
    }

    canvas.drawPath(tail(cx - gap), knotPaint);
    canvas.drawPath(tail(cx + gap), knotPaint);

    // Center knot, drawn last so it sits on top
    canvas.drawCircle(Offset(cx, cy), 5, knotPaint);
  }

  @override
  bool shouldRepaint(covariant _BowPainter oldDelegate) => false;
}