import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

/// Glass segmented control: a glossy black pill slides under the selected tab.
class GlassSegmented extends StatelessWidget {
  final List<String> labels;
  final List<IconData>? icons;
  final int index;
  final ValueChanged<int> onChanged;

  const GlassSegmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.icons,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: outfitGlass(radius: 26),
      child: LayoutBuilder(
        builder: (context, box) {
          final segW = box.maxWidth / labels.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                left: index * segW,
                top: 0,
                width: segW,
                height: box.maxHeight,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AuthColors.violetGlow.withValues(alpha: 0.4),
                        blurRadius: 14,
                        offset: const Offset(-2, 6),
                      ),
                      BoxShadow(
                        color: AuthColors.pinkGlow.withValues(alpha: 0.3),
                        blurRadius: 14,
                        offset: const Offset(2, 6),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i != index) {
                            HapticFeedback.selectionClick();
                            onChanged(i);
                          }
                        },
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icons != null) ...[
                                Icon(
                                  icons![i],
                                  size: 16,
                                  color: i == index
                                      ? Colors.white
                                      : AuthColors.ink.withValues(alpha: 0.6),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                labels[i],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: i == index
                                      ? Colors.white
                                      : AuthColors.ink.withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}