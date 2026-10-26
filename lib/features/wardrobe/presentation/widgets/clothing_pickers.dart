import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';

const kClothingCategoryGroups = <String, List<Map<String, dynamic>>>{
  'Tops': [
    {'name': 'T-Shirt', 'icon': Icons.checkroom_rounded},
    {'name': 'Shirt', 'icon': Icons.checkroom_rounded},
    {'name': 'Blouse', 'icon': Icons.checkroom_rounded},
    {'name': 'Sweater', 'icon': Icons.checkroom_rounded},
    {'name': 'Hoodie', 'icon': Icons.checkroom_rounded},
    {'name': 'Cardigan', 'icon': Icons.checkroom_rounded},
    {'name': 'Tank Top', 'icon': Icons.checkroom_rounded},
    {'name': 'Crop Top', 'icon': Icons.checkroom_rounded},
  ],
  'Bottoms': [
    {'name': 'Jeans', 'icon': Icons.accessibility_new_rounded},
    {'name': 'Trousers', 'icon': Icons.accessibility_new_rounded},
    {'name': 'Shorts', 'icon': Icons.accessibility_new_rounded},
    {'name': 'Skirt', 'icon': Icons.accessibility_new_rounded},
    {'name': 'Leggings', 'icon': Icons.accessibility_new_rounded},
  ],
  'Outerwear': [
    {'name': 'Jacket', 'icon': Icons.shield_rounded},
    {'name': 'Coat', 'icon': Icons.shield_rounded},
    {'name': 'Blazer', 'icon': Icons.shield_rounded},
  ],
  'Dresses & Jumpsuits': [
    {'name': 'Dress', 'icon': Icons.woman_rounded},
    {'name': 'Jumpsuit', 'icon': Icons.woman_rounded},
  ],
  'Shoes': [
    {'name': 'Sneakers', 'icon': Icons.snowshoeing_rounded},
    {'name': 'Boots', 'icon': Icons.snowshoeing_rounded},
    {'name': 'Heels', 'icon': Icons.snowshoeing_rounded},
    {'name': 'Sandals', 'icon': Icons.snowshoeing_rounded},
    {'name': 'Flats', 'icon': Icons.snowshoeing_rounded},
  ],
  'Bags & Accessories': [
    {'name': 'Bag', 'icon': Icons.shopping_bag_rounded},
    {'name': 'Hat', 'icon': Icons.face_rounded},
    {'name': 'Scarf', 'icon': Icons.category_rounded},
    {'name': 'Belt', 'icon': Icons.category_rounded},
    {'name': 'Jewelry', 'icon': Icons.diamond_rounded},
    {'name': 'Accessories', 'icon': Icons.category_rounded},
  ],
  'Other': [
    {'name': 'Other', 'icon': Icons.category_rounded},
  ],
};

const kClothingGroupIcons = <String, IconData>{
  'Tops': Icons.checkroom_rounded,
  'Bottoms': Icons.accessibility_new_rounded,
  'Outerwear': Icons.shield_rounded,
  'Dresses & Jumpsuits': Icons.woman_rounded,
  'Shoes': Icons.snowshoeing_rounded,
  'Bags & Accessories': Icons.shopping_bag_rounded,
  'Other': Icons.category_rounded,
};

const kClothingColors = [
  {'name': 'Black', 'swatch': Color(0xFF1A1A1A)},
  {'name': 'White', 'swatch': Color(0xFFFFFFFF)},
  {'name': 'Beige', 'swatch': Color(0xFFE8D9C3)},
  {'name': 'Brown', 'swatch': Color(0xFF6B4A34)},
  {'name': 'Grey', 'swatch': Color(0xFF9B9B9B)},
  {'name': 'Pink', 'swatch': Color(0xFFEA8EAB)},
  {'name': 'Red', 'swatch': Color(0xFFC62828)},
  {'name': 'Burgundy', 'swatch': Color(0xFF5A0016)},
  {'name': 'Orange', 'swatch': Color(0xFFE07A2C)},
  {'name': 'Yellow', 'swatch': Color(0xFFE8C93A)},
  {'name': 'Green', 'swatch': Color(0xFF4C7A4C)},
  {'name': 'Blue', 'swatch': Color(0xFF3E6BB8)},
  {'name': 'Purple', 'swatch': Color(0xFF7A5FC4)},
  {'name': 'Multicolor', 'swatch': Color(0xFFB79FE8)},
];

const kClothingSeasons = ['Summer', 'Winter', 'Spring/Fall', 'All Season'];

IconData seasonIcon(String? season) {
  switch (season) {
    case 'Summer':
      return Icons.wb_sunny_rounded;
    case 'Winter':
      return Icons.ac_unit_rounded;
    case 'Spring/Fall':
      return Icons.eco_rounded;
    case 'All Season':
      return Icons.all_inclusive_rounded;
    default:
      return Icons.help_outline_rounded;
  }
}

String? groupForCategory(String? category) {
  if (category == null) return null;
  for (final entry in kClothingCategoryGroups.entries) {
    if (entry.value.any((item) => item['name'] == category)) return entry.key;
  }
  return null;
}

// ───────────────────────── styling helpers ─────────────────────────

BoxDecoration _glass({double radius = 16}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  color: Colors.white.withValues(alpha: 0.72),
  border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
  boxShadow: const [
    BoxShadow(color: Color(0x145B3FA0), blurRadius: 14, offset: Offset(0, 6)),
  ],
);

BoxDecoration _glossyBlack({double radius = 16}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  gradient: const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
  ),
  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
  boxShadow: [
    BoxShadow(
      color: AuthColors.violetGlow.withValues(alpha: 0.35),
      blurRadius: 14,
      offset: const Offset(-2, 7),
    ),
    BoxShadow(
      color: AuthColors.pinkGlow.withValues(alpha: 0.3),
      blurRadius: 14,
      offset: const Offset(2, 7),
    ),
  ],
);

class _PickerChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const _PickerChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AuthColors.ink;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: selected ? _glossyBlack(radius: 20) : _glass(radius: 20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── pickers ─────────────────────────

/// Two-level category picker: a row of group tiles, then a short chip list
/// scoped to the selected group.
class CategoryPicker extends StatefulWidget {
  final String? selectedCategory;
  final ValueChanged<String> onSelected;

  const CategoryPicker({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
  });

  @override
  State<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<CategoryPicker> {
  late String _expandedGroup;

  @override
  void initState() {
    super.initState();
    _expandedGroup = groupForCategory(widget.selectedCategory) ??
        kClothingCategoryGroups.keys.first;
  }

  @override
  void didUpdateWidget(covariant CategoryPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedCategory != oldWidget.selectedCategory) {
      final group = groupForCategory(widget.selectedCategory);
      if (group != null) _expandedGroup = group;
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = kClothingCategoryGroups.keys.toList();
    final items = kClothingCategoryGroups[_expandedGroup]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: groups.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final group = groups[index];
              final selected = group == _expandedGroup;
              final fg = selected ? Colors.white : AuthColors.ink;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _expandedGroup = group);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  width: 88,
                  padding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  decoration: selected
                      ? _glossyBlack(radius: 22)
                      : _glass(radius: 22),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(kClothingGroupIcons[group], size: 24, color: fg),
                      const SizedBox(height: 8),
                      Text(
                        group,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Wrap(
            key: ValueKey(_expandedGroup),
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) {
              final name = item['name'] as String;
              return _PickerChip(
                label: name,
                selected: widget.selectedCategory == name,
                onTap: () => widget.onSelected(name),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

/// Horizontal scrolling color swatch picker.
class ColorPicker extends StatelessWidget {
  final String? selectedColor;
  final ValueChanged<String?> onSelected;

  const ColorPicker({
    super.key,
    required this.selectedColor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(vertical: 6),
        itemCount: kClothingColors.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final color = kClothingColors[index];
          final name = color['name'] as String;
          final swatch = color['swatch'] as Color;
          final selected = selectedColor == name;
          final lightSwatch = swatch.computeLuminance() > 0.6;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onSelected(selected ? null : name);
            },
            child: SizedBox(
              width: 52,
              child: Column(
                children: [
                  AnimatedScale(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    scale: selected ? 1.1 : 1,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: swatch,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? AuthColors.ink
                              : Colors.black.withValues(alpha: 0.1),
                          width: selected ? 2.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: swatch.withValues(
                              alpha: selected ? 0.55 : 0.25,
                            ),
                            blurRadius: selected ? 16 : 8,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: selected
                          ? Icon(
                        Icons.check_rounded,
                        size: 20,
                        color: lightSwatch ? AuthColors.ink : Colors.white,
                      )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AuthColors.ink : AuthColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Horizontal scrolling season picker with an icon per season.
class SeasonPicker extends StatelessWidget {
  final String? selectedSeason;
  final ValueChanged<String?> onSelected;

  const SeasonPicker({
    super.key,
    required this.selectedSeason,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: kClothingSeasons.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final season = kClothingSeasons[index];
          final selected = selectedSeason == season;
          return _PickerChip(
            label: season,
            icon: seasonIcon(season),
            selected: selected,
            onTap: () => onSelected(selected ? null : season),
          );
        },
      ),
    );
  }
}

BoxDecoration _pickerGlass({double radius = 18}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  color: Colors.white.withValues(alpha: 0.72),
  border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
  boxShadow: const [
    BoxShadow(color: Color(0x145B3FA0), blurRadius: 16, offset: Offset(0, 6)),
  ],
);

BoxDecoration _pickerSelected({double radius = 18}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  gradient: const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
  ),
  boxShadow: [
    BoxShadow(
      color: AuthColors.violetGlow.withValues(alpha: 0.35),
      blurRadius: 14,
      offset: const Offset(0, 6),
    ),
  ],
);

/// Glass pill: white glass when idle, glossy black when selected.
class GlassChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const GlassChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AuthColors.ink;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: selected ? _pickerSelected(radius: 19) : _pickerGlass(radius: 19),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

bool isCutoutImage(String url) =>
    url.split('?').first.toLowerCase().endsWith('.png');