import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show
    kClothingCategoryGroups,
    groupForCategory,
    GlassChoiceChip,
    isCutoutImage;

class OutfitItemPicker extends StatefulWidget {
  final List<ClothingItemEntity> items;
  final Set<String> selectedIds;
  final void Function(ClothingItemEntity item) onTap;

  const OutfitItemPicker({
    super.key,
    required this.items,
    required this.selectedIds,
    required this.onTap,
  });

  @override
  State<OutfitItemPicker> createState() => _OutfitItemPickerState();
}

class _OutfitItemPickerState extends State<OutfitItemPicker> {
  String? _activeGroup;

  List<String> _groupsPresent() {
    final present = <String>{};
    for (final item in widget.items) {
      present.add(groupForCategory(item.category) ?? 'Other');
    }
    return kClothingCategoryGroups.keys.where(present.contains).toList();
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groupsPresent();
    if (groups.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text('No items yet', style: TextStyle(color: AuthColors.muted)),
        ),
      );
    }
    if (_activeGroup == null || !groups.contains(_activeGroup)) {
      _activeGroup = groups.first;
    }

    final itemsInGroup = widget.items
        .where((i) => (groupForCategory(i.category) ?? 'Other') == _activeGroup)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: groups.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final group = groups[index];
              return Center(
                child: GlassChoiceChip(
                  label: group,
                  selected: group == _activeGroup,
                  onTap: () => setState(() => _activeGroup = group),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        if (itemsInGroup.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Nothing in this category',
              style: TextStyle(color: AuthColors.muted),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.8,
            ),
            itemCount: itemsInGroup.length,
            itemBuilder: (context, index) {
              final item = itemsInGroup[index];
              final selected = widget.selectedIds.contains(item.id);
              return GestureDetector(
                onTap: () => widget.onTap(item),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: Colors.white.withValues(alpha: 0.8),
                    border: Border.all(
                      color: selected ? AuthColors.ink : Colors.white,
                      width: selected ? 2.5 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: selected
                            ? AuthColors.violetGlow.withValues(alpha: 0.4)
                            : const Color(0x145B3FA0),
                        blurRadius: selected ? 16 : 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: Colors.white,
                          child: CachedNetworkImage(
                            imageUrl: item.imageUrl,
                            width: double.infinity,
                            height: double.infinity,
                            fit: isCutoutImage(item.imageUrl)
                                ? BoxFit.contain
                                : BoxFit.cover,
                            placeholder: (c, u) => Container(
                              color: AuthColors.lilac.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutBack,
                            scale: selected ? 1 : 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AuthColors.ink,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}