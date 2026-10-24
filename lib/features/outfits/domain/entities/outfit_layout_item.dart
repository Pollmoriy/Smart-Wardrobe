import 'package:equatable/equatable.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';

/// A wardrobe item placed on the outfit's collage canvas.
/// x/y are fractions (0..1) of the canvas size; rotation is in radians.
class OutfitLayoutItem extends Equatable {
  final ClothingItemEntity item;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final int zIndex;

  const OutfitLayoutItem({
    required this.item,
    this.x = 0.5,
    this.y = 0.5,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 0,
  });

  OutfitLayoutItem copyWith({
    double? x,
    double? y,
    double? scale,
    double? rotation,
    int? zIndex,
  }) {
    return OutfitLayoutItem(
      item: item,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
    );
  }

  @override
  List<Object?> get props => [item, x, y, scale, rotation, zIndex];
}