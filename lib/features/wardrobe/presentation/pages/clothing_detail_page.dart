import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';
import 'package:mm/features/wardrobe/presentation/bloc/wardrobe_bloc/wardrobe_bloc.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart';

String _weatherNote(String? season) {
  switch (season) {
    case 'Summer':
      return 'Best on warm, sunny days. Light and breathable.';
    case 'Winter':
      return 'Great for cold weather. Keeps you warm and cozy.';
    case 'Spring/Fall':
      return 'Perfect for mild, transitional weather.';
    case 'All Season':
      return 'Versatile enough to wear all year round.';
    default:
      return 'No season set yet. Add one to get styling tips.';
  }
}

Color? _swatchFor(String? colorName) {
  if (colorName == null) return null;
  for (final c in kClothingColors) {
    if (c['name'] == colorName) return c['swatch'] as Color;
  }
  return null;
}

BoxDecoration _tileDecoration({double radius = 24}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  color: Colors.white.withValues(alpha: 0.75),
  border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
  boxShadow: const [
    BoxShadow(color: Color(0x145B3FA0), blurRadius: 18, offset: Offset(0, 8)),
  ],
);

class ClothingDetailPage extends StatelessWidget {
  final String userId;
  final ClothingItemEntity item;

  const ClothingDetailPage({
    super.key,
    required this.userId,
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WardrobeBloc, WardrobeState>(
      listener: (context, state) {
        if (state is WardrobeLoadedState) {
          final stillExists = state.clothingItems.any((e) => e.id == item.id);
          if (!stillExists && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.pop(context);
          }
        }
      },
      builder: (context, state) {
        ClothingItemEntity current = item;
        if (state is WardrobeLoadedState) {
          final match = state.clothingItems.where((e) => e.id == item.id);
          if (match.isNotEmpty) current = match.first;
        }
        final group = groupForCategory(current.category) ?? 'Other';
        final swatch = _swatchFor(current.color);

        return AuthBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                child: AuthFadeIn(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AuthGlassIconButton(
                            icon: Icons.arrow_back_rounded,
                            onTap: () => Navigator.pop(context),
                          ),
                          const Spacer(),
                          _FavoriteButton(
                            isFavorite: current.isFavorite,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              context.read<WardrobeBloc>().add(
                                WardrobeToggleFavoriteEvent(
                                  userId: userId,
                                  itemId: current.id,
                                  isFavorite: !current.isFavorite,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Center(child: _HangingCard(imageUrl: current.imageUrl)),
                      const SizedBox(height: 26),
                      Text(
                        current.name,
                        style: AuthText.headline.copyWith(fontSize: 34),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AuthColors.ink,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              current.category,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            group,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AuthColors.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _InfoTile(
                              label: 'COLOR',
                              value: current.color ?? 'Not set',
                              leading: Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: swatch ?? Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    width: 1.5,
                                  ),
                                  boxShadow: swatch == null
                                      ? null
                                      : [
                                    BoxShadow(
                                      color:
                                      swatch.withValues(alpha: 0.45),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: swatch == null
                                    ? const Icon(
                                  Icons.help_outline_rounded,
                                  color: AuthColors.muted,
                                )
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _InfoTile(
                              label: 'SEASON',
                              value: current.season ?? 'Not set',
                              leading: Container(
                                width: 54,
                                height: 54,
                                decoration: const BoxDecoration(
                                  color: AuthColors.ink,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  seasonIcon(current.season),
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _InfoTile(
                              label: 'TYPE',
                              value: group,
                              leading: Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: AuthColors.lilac.withValues(alpha: 0.6),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  kClothingGroupIcons[group] ??
                                      Icons.category_rounded,
                                  color: AuthColors.ink,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: _tileDecoration(radius: 24),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AuthColors.sky.withValues(alpha: 0.7),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                seasonIcon(current.season),
                                size: 20,
                                color: AuthColors.ink,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'WEATHER FIT',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.3,
                                      color: AuthColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _weatherNote(current.season),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.45,
                                      color: AuthColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: AuthPrimaryButton(
                              label: 'Edit details',
                              loading: false,
                              onPressed: () => _openEditSheet(context, current),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: GestureDetector(
                              onTap: () => _confirmDelete(context, current.id),
                              child: Container(
                                height: 60,
                                decoration: _tileDecoration(radius: 30),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.delete_outline_rounded,
                                      size: 20,
                                      color: AuthColors.error,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Remove',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AuthColors.error,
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
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, String itemId) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Remove item?',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
        content: const Text(
          'This will permanently remove it from your closet.',
          style: TextStyle(color: AuthColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(color: AuthColors.muted)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<WardrobeBloc>().add(
                WardrobeDeleteClothingItemEvent(
                  userId: userId,
                  itemId: itemId,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AuthColors.ink,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: const Text('Remove', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _openEditSheet(BuildContext context, ClothingItemEntity current) {
    final bloc = context.read<WardrobeBloc>();
    final nameController = TextEditingController(text: current.name);
    String? color = current.color;
    String? season = current.season;
    String category = current.category;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                12,
                12,
                12,
                12 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.88,
                ),
                child: GlassPanel(
                  radius: 30,
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: AuthColors.ink.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const Text(
                          'Edit item',
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            color: AuthColors.ink,
                          ),
                        ),
                        const SizedBox(height: 20),
                        AuthField(
                          label: 'Name',
                          hint: 'Item name',
                          controller: nameController,
                          textInputAction: TextInputAction.done,
                        ),
                        const SizedBox(height: 22),
                        label('Category'),
                        CategoryPicker(
                          selectedCategory: category,
                          onSelected: (name) =>
                              setSheetState(() => category = name),
                        ),
                        const SizedBox(height: 22),
                        label('Color'),
                        ColorPicker(
                          selectedColor: color,
                          onSelected: (name) =>
                              setSheetState(() => color = name),
                        ),
                        const SizedBox(height: 18),
                        label('Season'),
                        SeasonPicker(
                          selectedSeason: season,
                          onSelected: (s) => setSheetState(() => season = s),
                        ),
                        const SizedBox(height: 26),
                        AuthPrimaryButton(
                          label: 'Save changes',
                          loading: false,
                          onPressed: () {
                            final newName = nameController.text.trim();
                            bloc.add(
                              WardrobeUpdateClothingItemEvent(
                                userId: userId,
                                itemId: current.id,
                                updates: {
                                  if (newName.isNotEmpty) 'name': newName,
                                  'category': category,
                                  'color': color,
                                  'season': season,
                                },
                              ),
                            );
                            Navigator.pop(sheetContext);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(nameController.dispose);
  }
}

class _FavoriteButton extends StatelessWidget {
  final bool isFavorite;
  final VoidCallback onTap;

  const _FavoriteButton({required this.isFavorite, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 46,
        height: 46,
        child: GlassPanel(
          radius: 23,
          blur: 12,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                key: ValueKey(isFavorite),
                size: 22,
                color: isFavorite ? AuthColors.pinkGlow : AuthColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final Widget leading;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 14),
      decoration: _tileDecoration(radius: 24),
      child: Column(
        children: [
          leading,
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: AuthColors.muted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: AuthColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Garment photo hanging from a hanger, gently swaying.
class _HangingCard extends StatefulWidget {
  final String imageUrl;
  const _HangingCard({required this.imageUrl});

  @override
  State<_HangingCard> createState() => _HangingCardState();
}

class _HangingCardState extends State<_HangingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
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
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value) * 2 - 1; // -1..1
        return Transform.rotate(
          alignment: Alignment.topCenter,
          angle: t * 0.022,
          child: child,
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: const Size(260, 64),
            painter: _HangerPainter(),
          ),
          Transform.translate(
            offset: const Offset(0, -6),
            child: Container(
              width: 250,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AuthColors.violetGlow.withValues(alpha: 0.25),
                    blurRadius: 30,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
                child: ColoredBox(
                  color: Colors.white,
                  child: CachedNetworkImage(
                    imageUrl: widget.imageUrl,
                    height: 300,
                    width: double.infinity,
                    fit: isCutoutImage(widget.imageUrl)
                        ? BoxFit.contain
                        : BoxFit.cover,
                    placeholder: (context, url) => Container(
                      height: 300,
                      color: AuthColors.lilac.withValues(alpha: 0.25),
                    ),
                    errorWidget: (context, url, error) => Container(
                      height: 300,
                      color: AuthColors.lilac.withValues(alpha: 0.25),
                      child: const Icon(
                        Icons.broken_image_outlined,
                        color: AuthColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HangerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final paint = Paint()
      ..color = AuthColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final hook = Path()
      ..moveTo(cx, 36)
      ..lineTo(cx, 30)
      ..cubicTo(cx, 22, cx + 11, 20, cx + 11, 11)
      ..cubicTo(cx + 11, 2, cx - 9, 2, cx - 9, 11);
    canvas.drawPath(hook, paint);

    final body = Path()
      ..moveTo(cx, 36)
      ..lineTo(cx - 104, size.height - 4)
      ..lineTo(cx + 104, size.height - 4)
      ..close();
    canvas.drawPath(body, paint);
  }

  @override
  bool shouldRepaint(covariant _HangerPainter oldDelegate) => false;
}