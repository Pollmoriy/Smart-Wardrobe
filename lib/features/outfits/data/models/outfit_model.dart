import 'package:mm/features/outfits/domain/entities/outfit.dart';
import 'package:mm/features/outfits/domain/entities/outfit_layout_item.dart';
import 'package:mm/features/wardrobe/data/models/clothing_item_model.dart';

class OutfitModel extends OutfitEntity {
  const OutfitModel({
    required super.id,
    required super.userId,
    super.occasion,
    super.style,
    super.season,
    super.aiExplanation,
    super.isFavorite = false,
    required super.createdAt,
    super.items = const [],
  });

  factory OutfitModel.fromJson(Map<String, dynamic> json) {
    final itemsJson = (json['outfit_items'] as List?) ?? [];
    final items = itemsJson
        .where((e) => e['wardrobe'] != null)
        .map((e) {
      final wardrobeJson = e['wardrobe'] as Map<String, dynamic>;
      return OutfitLayoutItem(
        item: ClothingItemModel.fromJson(wardrobeJson),
        x: (e['pos_x'] as num?)?.toDouble() ?? 0.5,
        y: (e['pos_y'] as num?)?.toDouble() ?? 0.5,
        scale: (e['scale'] as num?)?.toDouble() ?? 1.0,
        rotation: (e['rotation'] as num?)?.toDouble() ?? 0.0,
        zIndex: (e['z_index'] as num?)?.toInt() ?? 0,
      );
    })
        .toList();

    return OutfitModel(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      occasion: json['occasion'],
      style: json['style'],
      season: json['season'],
      aiExplanation: json['ai_explanation'],
      isFavorite: json['is_favorite'] ?? false,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      items: items,
    );
  }
}