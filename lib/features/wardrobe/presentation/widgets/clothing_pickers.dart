import 'package:flutter/material.dart';
import 'package:mm/core/theme/app_theme.dart';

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

/// Two-level category picker: a compact row of group tiles, then a short
/// chip list scoped to the selected group — replaces a flat 29-item wrap.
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
    _expandedGroup =
        groupForCategory(widget.selectedCategory) ??
            kClothingCategoryGroups.keys.first;
  }

  @override
  Widget build(BuildContext context) {
    final groups = kClothingCategoryGroups.keys.toList();
    final items = kClothingCategoryGroups[_expandedGroup]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: groups.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final group = groups[index];
              final selected = group == _expandedGroup;
              return GestureDetector(
                onTap: () => setState(() => _expandedGroup = group),
                child: Container(
                  width: 84,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.primaryColor : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? AppTheme.primaryColor
                          : AppTheme.mutedColor.withValues(alpha: 0.8),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        kClothingGroupIcons[group],
                        size: 22,
                        color: selected ? Colors.white : AppTheme.textSecondary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        group,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppTheme.textPrimary,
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            final name = item['name'] as String;
            final selected = widget.selectedCategory == name;
            return GestureDetector(
              onTap: () => widget.onSelected(name),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppTheme.inkColor : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? AppTheme.inkColor
                        : AppTheme.mutedColor.withValues(alpha: 0.8),
                  ),
                ),
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppTheme.textPrimary,
                  ),
                ),
              ),
            );
          }).toList(),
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
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kClothingColors.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final color = kClothingColors[index];
          final name = color['name'] as String;
          final swatch = color['swatch'] as Color;
          final selected = selectedColor == name;
          return GestureDetector(
            onTap: () => onSelected(selected ? null : name),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: swatch,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? AppTheme.primaryColor : AppTheme.mutedColor,
                      width: selected ? 3 : 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppTheme.textPrimary : AppTheme.textSecondary,
                  ),
                ),
              ],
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
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kClothingSeasons.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final season = kClothingSeasons[index];
          final selected = selectedSeason == season;
          return GestureDetector(
            onTap: () => onSelected(selected ? null : season),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppTheme.primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? AppTheme.primaryColor
                      : AppTheme.mutedColor.withValues(alpha: 0.8),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    seasonIcon(season),
                    size: 16,
                    color: selected ? Colors.white : AppTheme.secondaryColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    season,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppTheme.textPrimary,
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