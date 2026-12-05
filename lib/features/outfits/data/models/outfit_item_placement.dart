/// A lightweight placement record used only when saving an outfit — pairs a
/// wardrobe item id with its position/scale/rotation on the collage canvas.
class OutfitItemPlacement {
  final String itemId;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final int zIndex;

  const OutfitItemPlacement({
    required this.itemId,
    this.x = 0.5,
    this.y = 0.5,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 0,
  });
}