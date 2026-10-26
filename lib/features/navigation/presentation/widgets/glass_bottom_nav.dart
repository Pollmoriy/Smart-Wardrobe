import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';

class GlassNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const GlassNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Floating glass navigation bar with a glossy black pill that slides
/// under the active tab. [badges] maps a tab index to an unread counter.
class GlassBottomNav extends StatelessWidget {
  final int currentIndex;
  final List<GlassNavItem> items;
  final ValueChanged<int> onTap;
  final Map<int, int> badges;

  const GlassBottomNav({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
    this.badges = const {},
  });

  static const double _height = 68;
  static const double _pad = 6;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: GlassPanel(
          radius: 32,
          blur: 24,
          child: SizedBox(
            height: _height,
            child: LayoutBuilder(
              builder: (context, box) {
                final itemW = (box.maxWidth - _pad * 2) / items.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      left: _pad + currentIndex * itemW,
                      top: _pad,
                      width: itemW,
                      height: _height - _pad * 2,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AuthColors.violetGlow.withValues(alpha: 0.4),
                              blurRadius: 16,
                              offset: const Offset(-3, 7),
                            ),
                            BoxShadow(
                              color: AuthColors.pinkGlow.withValues(alpha: 0.35),
                              blurRadius: 16,
                              offset: const Offset(3, 7),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _pad),
                      child: Row(
                        children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                              child: _NavButton(
                                item: items[i],
                                active: i == currentIndex,
                                badge: badges[i] ?? 0,
                                onTap: () {
                                  if (i != currentIndex) {
                                    HapticFeedback.selectionClick();
                                  }
                                  onTap(i);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final GlassNavItem item;
  final bool active;
  final int badge;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.active,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.white : AuthColors.ink.withValues(alpha: 0.55);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedScale(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                scale: active ? 1.12 : 1,
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  size: 23,
                  color: color,
                ),
              ),
              if (badge > 0)
                Positioned(
                  right: -9,
                  top: -6,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AuthColors.pinkGlow,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: active ? const Color(0xFF0B0B0E) : Colors.white,
                        width: 1.6,
                      ),
                    ),
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: TextStyle(
              fontSize: 10,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              letterSpacing: 0.2,
              color: color,
            ),
            child: Text(item.label, maxLines: 1),
          ),
        ],
      ),
    );
  }
}