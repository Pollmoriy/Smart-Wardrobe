import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_item_picker.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show GlassChoiceChip;
import 'dart:ui' show ImageFilter;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show GlassChoiceChip, isCutoutImage;

BoxDecoration outfitGlass({double radius = 18}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  color: Colors.white.withValues(alpha: 0.72),
  border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
  boxShadow: const [
    BoxShadow(color: Color(0x145B3FA0), blurRadius: 18, offset: Offset(0, 8)),
  ],
);

class OutfitSheetHandle extends StatelessWidget {
  const OutfitSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 4,
    decoration: BoxDecoration(
      color: AuthColors.ink.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

class OutfitSectionLabel extends StatelessWidget {
  final String text;
  const OutfitSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.3,
        color: AuthColors.muted,
      ),
    ),
  );
}

class OutfitChipWrap extends StatelessWidget {
  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;

  const OutfitChipWrap({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options
          .map(
            (o) => GlassChoiceChip(
          label: o,
          selected: selected == o,
          onTap: () => onSelected(o),
        ),
      )
          .toList(),
    );
  }
}

class OutfitPageHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final VoidCallback onBack;

  const OutfitPageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AuthGlassIconButton(icon: Icons.arrow_back_rounded, onTap: onBack),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.8,
                  color: AuthColors.muted,
                ),
              ),
              Text(title, style: AuthText.headline.copyWith(fontSize: 28)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Fade + slide-up entrance with a small stagger by index.
class OutfitAppear extends StatelessWidget {
  final int index;
  final Widget child;

  const OutfitAppear({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (index % 8) * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// Card shrinks slightly while pressed.
class OutfitPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const OutfitPressable({super.key, required this.child, required this.onTap});

  @override
  State<OutfitPressable> createState() => _OutfitPressableState();
}

class _OutfitPressableState extends State<OutfitPressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Round glossy black icon button with violet/pink glow.
class OutfitGlossyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const OutfitGlossyButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 50,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: AuthColors.violetGlow.withValues(alpha: 0.45),
              blurRadius: 16,
              offset: const Offset(-3, 7),
            ),
            BoxShadow(
              color: AuthColors.pinkGlow.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(3, 7),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.52),
      ),
    );
  }
}

/// Full-width white glass pill button (secondary action).
class OutfitGlassButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final Color color;

  const OutfitGlassButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color = AuthColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        decoration: outfitGlass(radius: 30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OutfitHeartButton extends StatelessWidget {
  final bool isFavorite;
  final double size;
  final VoidCallback onTap;

  const OutfitHeartButton({
    super.key,
    required this.isFavorite,
    required this.onTap,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8)],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: Icon(
            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            key: ValueKey(isFavorite),
            size: size * 0.5,
            color: isFavorite
                ? AuthColors.pinkGlow
                : AuthColors.ink.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }
}

class OutfitEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const OutfitEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
        child: GlassPanel(
          radius: 32,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AuthColors.ink,
                  boxShadow: [
                    BoxShadow(
                      color: AuthColors.violetGlow.withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(subtitle, textAlign: TextAlign.center, style: AuthText.subtitle),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 22),
                AuthPrimaryButton(
                  label: actionLabel!,
                  loading: false,
                  onPressed: onAction!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class OutfitSkeleton extends StatefulWidget {
  const OutfitSkeleton({super.key});

  @override
  State<OutfitSkeleton> createState() => _OutfitSkeletonState();
}

class _OutfitSkeletonState extends State<OutfitSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final o = 0.35 + 0.3 * _c.value;
        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.66,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemCount: 6,
          itemBuilder: (_, __) => Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: o),
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        );
      },
    );
  }
}

/// Glass orb that pulses while sparkles orbit around it (loading state).
class OutfitPulseOrb extends StatefulWidget {
  final IconData icon;
  final double size;

  const OutfitPulseOrb({
    super.key,
    this.icon = Icons.auto_awesome_rounded,
    this.size = 110,
  });

  @override
  State<OutfitPulseOrb> createState() => _OutfitPulseOrbState();
}

class _OutfitPulseOrbState extends State<OutfitPulseOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 1.9,
      height: s * 1.9,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 2 * math.pi;
          final pulse = 1 + 0.05 * math.sin(t * 2);
          return Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Transform.translate(
                  offset: Offset(
                    math.cos(t + i * 2 * math.pi / 3),
                    math.sin(t + i * 2 * math.pi / 3),
                  ) *
                      (s * 0.82),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 12.0 + i * 4,
                    color: i.isEven ? AuthColors.violetGlow : AuthColors.pinkGlow,
                  ),
                ),
              Transform.scale(
                scale: pulse,
                child: SizedBox(
                  width: s,
                  height: s,
                  child: GlassPanel(
                    radius: s / 2,
                    blur: 10,
                    child: Center(
                      child: Icon(widget.icon, size: s * 0.4, color: AuthColors.ink),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Glass bottom sheet with the category-tabbed item picker. Returns the tapped item.
Future<ClothingItemEntity?> showOutfitItemPickerSheet(
    BuildContext context,
    List<ClothingItemEntity> available,
    ) {
  return showModalBottomSheet<ClothingItemEntity>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.78,
        ),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Center(child: OutfitSheetHandle()),
                const SizedBox(height: 16),
                const Text(
                  'Add an item',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                OutfitItemPicker(
                  items: available,
                  selectedIds: const {},
                  onTap: (item) => Navigator.pop(sheetContext, item),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Draws one wardrobe item inside a collage.
/// - Transparent cutouts (PNG): no frame, a soft shadow that follows the
///   shape of the garment, like a real flat-lay.
/// - Older rectangular photos (JPEG): rounded frame, as before.
class OutfitItemImage extends StatelessWidget {
  final String imageUrl;
  final double radius;

  const OutfitItemImage({super.key, required this.imageUrl, this.radius = 12});

  @override
  Widget build(BuildContext context) {
    if (!isCutoutImage(imageUrl)) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius + 2),
          boxShadow: [
            BoxShadow(
              color: AuthColors.violetGlow.withValues(alpha: 0.2),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: CachedNetworkImage(imageUrl: imageUrl, fit: BoxFit.cover),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final s = constraints.maxWidth;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Shadow: the same cutout tinted and blurred, shifted down.
            Transform.translate(
              offset: Offset(0, s * 0.03),
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: s * 0.025, sigmaY: s * 0.025),
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    AuthColors.violetGlow.withValues(alpha: 0.4),
                    BlendMode.srcIn,
                  ),
                  child: CachedNetworkImage(imageUrl: imageUrl, fit: BoxFit.contain),
                ),
              ),
            ),
            CachedNetworkImage(imageUrl: imageUrl, fit: BoxFit.contain),
          ],
        );
      },
    );
  }
}