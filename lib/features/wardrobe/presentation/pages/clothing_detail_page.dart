import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/core/theme/app_theme.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';
import 'package:mm/features/wardrobe/presentation/bloc/wardrobe_bloc/wardrobe_bloc.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart';

String _weatherNote(String? season) {
  switch (season) {
    case 'Summer':
      return 'Best worn on warm, sunny days — light and breathable.';
    case 'Winter':
      return 'Great for cold weather — keeps you warm and cozy.';
    case 'Spring/Fall':
      return 'Perfect for mild, transitional weather.';
    case 'All Season':
      return 'Versatile enough to wear all year round.';
    default:
      return 'Season not set yet — add one to get styling tips.';
  }
}

Color? _swatchFor(String? colorName) {
  final match = kClothingColors.firstWhere(
        (c) => c['name'] == colorName,
    orElse: () => const {},
  );
  return match['swatch'] as Color?;
}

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

        return Scaffold(
          backgroundColor: const Color(0xFFFBF3E7), // warm journal paper
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _circleButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                      _circleButton(
                        icon: current.isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        iconColor: current.isFavorite
                            ? AppTheme.primaryColor
                            : AppTheme.textPrimary,
                        onTap: () {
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
                  const SizedBox(height: 18),

                  Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 260,
                          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.inkColor.withValues(
                                  alpha: 0.10,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.checkroom_rounded,
                                size: 34,
                                color: AppTheme.secondaryColor.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: CachedNetworkImage(
                                  imageUrl: current.imageUrl,
                                  height: 220,
                                  width: double.infinity,
                                  fit: BoxFit.contain,
                                  placeholder: (context, url) => Container(
                                    height: 220,
                                    color: AppTheme.mutedColor.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                        height: 220,
                                        color: AppTheme.mutedColor,
                                        child: const Icon(
                                          Icons.broken_image_outlined,
                                        ),
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: -14,
                          left: -10,
                          child: Transform.rotate(
                            angle: -pi / 10,
                            child: Container(
                              width: 64,
                              height: 26,
                              decoration: BoxDecoration(
                                color: AppTheme.highlightColor.withValues(
                                  alpha: 0.85,
                                ),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  Text(
                    current.name,
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    current.category,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: current.color != null
                                  ? _swatchFor(current.color)
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.mutedColor,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.inkColor.withValues(
                                    alpha: 0.08,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: current.color == null
                                ? const Icon(
                              Icons.help_outline_rounded,
                              color: AppTheme.textLight,
                            )
                                : null,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            current.color ?? 'No color',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 24),
                      Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppTheme.highlightColor.withValues(
                                alpha: 0.35,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              seasonIcon(current.season),
                              color: AppTheme.secondaryColor,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            current.season ?? 'No season',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppTheme.mutedColor.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Text(
                      _weatherNote(current.season),
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        fontSize: 14,
                        height: 1.5,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openEditSheet(context, current),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.textPrimary,
                            side: BorderSide(color: AppTheme.mutedColor),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _confirmDelete(context, current.id),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Remove',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.secondaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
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
        );
      },
    );
  }

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = AppTheme.textPrimary,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.inkColor.withValues(alpha: 0.08),
              blurRadius: 8,
            ),
          ],
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String itemId) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Remove Item?",
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          "This will permanently remove this item from your closet.",
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              "Cancel",
              style: TextStyle(color: AppTheme.textSecondary),
            ),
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
              backgroundColor: AppTheme.secondaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text("Remove", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _openEditSheet(BuildContext context, ClothingItemEntity current) {
    final bloc = context.read<WardrobeBloc>();
    String? color = current.color;
    String? season = current.season;
    String category = current.category;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                24 + MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: AppTheme.mutedColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      "Edit Item",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _sheetLabel("Category"),
                    const SizedBox(height: 10),
                    CategoryPicker(
                      selectedCategory: category,
                      onSelected: (name) => setSheetState(() => category = name),
                    ),
                    const SizedBox(height: 20),
                    _sheetLabel("Color"),
                    const SizedBox(height: 10),
                    ColorPicker(
                      selectedColor: color,
                      onSelected: (name) => setSheetState(() => color = name),
                    ),
                    const SizedBox(height: 20),
                    _sheetLabel("Season"),
                    const SizedBox(height: 10),
                    SeasonPicker(
                      selectedSeason: season,
                      onSelected: (s) => setSheetState(() => season = s),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          bloc.add(
                            WardrobeUpdateClothingItemEvent(
                              userId: userId,
                              itemId: current.id,
                              updates: {
                                'category': category,
                                'color': color,
                                'season': season,
                              },
                            ),
                          );
                          Navigator.pop(sheetContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          "Save Changes",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _sheetLabel(String text) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppTheme.textSecondary,
      letterSpacing: 0.4,
    ),
  );

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppTheme.primaryColor
                : AppTheme.mutedColor.withValues(alpha: 0.8),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}