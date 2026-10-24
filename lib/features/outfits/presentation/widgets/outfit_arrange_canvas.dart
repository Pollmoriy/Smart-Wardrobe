import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/outfits/data/models/outfit_item_placement.dart';
import 'package:mm/features/outfits/domain/entities/outfit_layout_item.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';

const double kOutfitCanvasWidth = 320;
const double kOutfitCanvasHeight = 420;
const double kOutfitItemBaseSize = 100;

/// Minimum gap (in canvas px) between an item and the board edge.
const double _kEdgeMargin = 6;

class _Arranged {
  final ClothingItemEntity item;
  double x;
  double y;
  double scale;
  double rotation;
  int zIndex;

  _Arranged({
    required this.item,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 0,
  });
}

/// Immutable copy of one item's state, used for undo.
class _Snap {
  final ClothingItemEntity item;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final int zIndex;

  _Snap(_Arranged a)
      : item = a.item,
        x = a.x,
        y = a.y,
        scale = a.scale,
        rotation = a.rotation,
        zIndex = a.zIndex;

  _Arranged toArranged() => _Arranged(
    item: item,
    x: x,
    y: y,
    scale: scale,
    rotation: rotation,
    zIndex: zIndex,
  );
}

const _scatterSpots = [
  Offset(0.30, 0.20),
  Offset(0.68, 0.18),
  Offset(0.30, 0.48),
  Offset(0.70, 0.50),
  Offset(0.28, 0.78),
  Offset(0.70, 0.80),
  Offset(0.50, 0.34),
  Offset(0.50, 0.64),
];

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AuthColors.ink.withValues(alpha: 0.07);
    const gap = 22.0;
    for (double x = gap; x < size.width; x += gap) {
      for (double y = gap; y < size.height; y += gap) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) => false;
}

/// Interactive flat-lay board.
/// - one finger: move an item
/// - two fingers on an item: resize + rotate
/// - tap an item: select it and use the toolbar
/// Items can never leave the board.
class OutfitArrangeCanvas extends StatefulWidget {
  final List<ClothingItemEntity> initialItems;
  final ValueChanged<List<OutfitItemPlacement>> onChanged;
  final Future<ClothingItemEntity?> Function() onRequestAddItem;

  const OutfitArrangeCanvas({
    super.key,
    required this.initialItems,
    required this.onChanged,
    required this.onRequestAddItem,
  });

  @override
  State<OutfitArrangeCanvas> createState() => _OutfitArrangeCanvasState();
}

class _OutfitArrangeCanvasState extends State<OutfitArrangeCanvas> {
  late List<_Arranged> _arranged;
  final List<List<_Snap>> _history = [];
  int _topZ = 0;
  _Arranged? _selected;

  // Gesture baselines (scale/rotation at the start of a pinch).
  double _startScale = 1;
  double _startRotation = 0;
  int _lastPointerCount = 1;

  @override
  void initState() {
    super.initState();
    _arranged = _scatter(widget.initialItems);
    WidgetsBinding.instance.addPostFrameCallback((_) => _emit());
  }

  List<_Arranged> _scatter(List<ClothingItemEntity> items) {
    final random = Random(items.length);
    final positions = <_Arranged>[];
    for (var i = 0; i < items.length; i++) {
      final spot = _scatterSpots[i % _scatterSpots.length];
      final a = _Arranged(
        item: items[i],
        x: spot.dx,
        y: spot.dy,
        rotation: (random.nextDouble() - 0.5) * 0.35,
        zIndex: i,
      );
      _keepInside(a);
      positions.add(a);
    }
    _topZ = items.length;
    return positions;
  }

  /// Keeps the item's rotated bounding box fully inside the board.
  /// Positions are normalized (0..1), so this does not depend on screen size.
  void _keepInside(_Arranged a) {
    final bb = kOutfitItemBaseSize *
        a.scale *
        (cos(a.rotation).abs() + sin(a.rotation).abs());
    final hx = (bb / 2 + _kEdgeMargin) / kOutfitCanvasWidth;
    final hy = (bb / 2 + _kEdgeMargin) / kOutfitCanvasHeight;
    a.x = hx >= 0.5 ? 0.5 : a.x.clamp(hx, 1 - hx);
    a.y = hy >= 0.5 ? 0.5 : a.y.clamp(hy, 1 - hy);
  }

  void _emit() {
    widget.onChanged(
      _arranged
          .map(
            (a) => OutfitItemPlacement(
          itemId: a.item.id,
          x: a.x,
          y: a.y,
          scale: a.scale,
          rotation: a.rotation,
          zIndex: a.zIndex,
        ),
      )
          .toList(),
    );
  }

  // ── history ──

  void _pushHistory() {
    _history.add(_arranged.map(_Snap.new).toList());
    if (_history.length > 30) _history.removeAt(0);
  }

  void _undo() {
    if (_history.isEmpty) return;
    HapticFeedback.selectionClick();
    final snap = _history.removeLast();
    setState(() {
      _arranged = snap.map((s) => s.toArranged()).toList();
      _topZ = _arranged.fold<int>(0, (m, a) => max(m, a.zIndex));
      _selected = null;
    });
    _emit();
  }

  // ── actions ──

  void _bringToFront(_Arranged a) {
    _topZ++;
    a.zIndex = _topZ;
  }

  void _sendToBack(_Arranged a) {
    final minZ = _arranged.fold<int>(a.zIndex, (m, e) => min(m, e.zIndex));
    a.zIndex = minZ - 1;
  }

  Future<void> _addItem() async {
    final item = await widget.onRequestAddItem();
    if (item == null || !mounted) return;
    _pushHistory();
    setState(() {
      _topZ++;
      final a = _Arranged(item: item, x: 0.5, y: 0.5, zIndex: _topZ);
      _arranged.add(a);
      _selected = a;
    });
    _emit();
  }

  void _deleteSelected() {
    if (_selected == null) return;
    _pushHistory();
    setState(() {
      _arranged.remove(_selected);
      _selected = null;
    });
    _emit();
  }

  void _rotateSelected(double delta) {
    final a = _selected;
    if (a == null) return;
    _pushHistory();
    setState(() {
      a.rotation += delta;
      _keepInside(a);
    });
    _emit();
  }

  void _scaleSelected(double delta) {
    final a = _selected;
    if (a == null) return;
    _pushHistory();
    setState(() {
      a.scale = (a.scale + delta).clamp(0.5, 2.2);
      _keepInside(a);
    });
    _emit();
  }

  void _frontSelected() {
    final a = _selected;
    if (a == null) return;
    _pushHistory();
    setState(() => _bringToFront(a));
    _emit();
  }

  void _backSelected() {
    final a = _selected;
    if (a == null) return;
    _pushHistory();
    setState(() => _sendToBack(a));
    _emit();
  }

  void _autoArrange() {
    if (_arranged.isEmpty) return;
    HapticFeedback.lightImpact();
    _pushHistory();
    setState(() {
      _arranged = _scatter(_arranged.map((a) => a.item).toList());
      _selected = null;
    });
    _emit();
  }

  // ── UI ──

  Widget _corner() => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: AuthColors.ink, width: 2),
    ),
  );

  Widget _boardButton({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1 : 0.35,
        child: Container(
          width: 40,
          height: 40,
          decoration: outfitGlass(radius: 20),
          child: Icon(icon, size: 20, color: AuthColors.ink),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: kOutfitCanvasWidth / kOutfitCanvasHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;
              final sorted = [..._arranged]
                ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selected = null),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x225B3FA0),
                              blurRadius: 30,
                              offset: Offset(0, 14),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: CustomPaint(painter: _DotGridPainter()),
                        ),
                      ),
                    ),
                  ),
                  ...sorted.map((a) {
                    final size =
                        kOutfitItemBaseSize * a.scale * (w / kOutfitCanvasWidth);
                    final isSelected = _selected == a;
                    return Positioned(
                      left: a.x * w - size / 2,
                      top: a.y * h - size / 2,
                      width: size,
                      height: size,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selected = a);
                        },
                        onScaleStart: (details) {
                          _pushHistory();
                          HapticFeedback.selectionClick();
                          setState(() {
                            _bringToFront(a);
                            _selected = a;
                            _startScale = a.scale;
                            _startRotation = a.rotation;
                            _lastPointerCount = details.pointerCount;
                          });
                        },
                        onScaleUpdate: (details) {
                          setState(() {
                            // Re-baseline when a finger is added/removed.
                            if (details.pointerCount != _lastPointerCount) {
                              _lastPointerCount = details.pointerCount;
                              _startScale = a.scale;
                              _startRotation = a.rotation;
                            }
                            a.x += details.focalPointDelta.dx / w;
                            a.y += details.focalPointDelta.dy / h;
                            if (details.pointerCount >= 2) {
                              a.scale =
                                  (_startScale * details.scale).clamp(0.5, 2.2);
                              a.rotation = _startRotation + details.rotation;
                            }
                            _keepInside(a);
                          });
                          _emit();
                        },
                        child: Transform.rotate(
                          angle: a.rotation,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: isSelected
                                        ? Border.all(
                                      color: AuthColors.ink,
                                      width: 2,
                                    )
                                        : null,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AuthColors.violetGlow
                                            .withValues(alpha: 0.2),
                                        blurRadius: 12,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: CachedNetworkImage(
                                      imageUrl: a.item.imageUrl,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              if (isSelected) ...[
                                Positioned(left: -5, top: -5, child: _corner()),
                                Positioned(right: -5, top: -5, child: _corner()),
                                Positioned(left: -5, bottom: -5, child: _corner()),
                                Positioned(right: -5, bottom: -5, child: _corner()),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),

                  // Undo + auto-arrange (top-left)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Row(
                      children: [
                        _boardButton(
                          icon: Icons.undo_rounded,
                          onTap: _history.isEmpty ? null : _undo,
                        ),
                        const SizedBox(width: 8),
                        _boardButton(
                          icon: Icons.auto_fix_high_rounded,
                          onTap: _arranged.isEmpty ? null : _autoArrange,
                        ),
                      ],
                    ),
                  ),

                  // Add item (top-right)
                  Positioned(
                    top: 10,
                    right: 12,
                    child: OutfitGlossyButton(
                      icon: Icons.add_rounded,
                      size: 42,
                      onTap: _addItem,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _selected == null
              ? Container(
            key: const ValueKey('hint'),
            padding: const EdgeInsets.symmetric(vertical: 14),
            alignment: Alignment.center,
            child: const Text(
              'Drag to move · pinch to resize & rotate',
              style: TextStyle(fontSize: 12.5, color: AuthColors.muted),
            ),
          )
              : Container(
            key: const ValueKey('toolbar'),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            decoration: outfitGlass(radius: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _tool(Icons.rotate_left_rounded, () => _rotateSelected(-pi / 12)),
                _tool(Icons.rotate_right_rounded, () => _rotateSelected(pi / 12)),
                _tool(Icons.zoom_out_rounded, () => _scaleSelected(-0.15)),
                _tool(Icons.zoom_in_rounded, () => _scaleSelected(0.15)),
                _tool(Icons.flip_to_front_rounded, _frontSelected),
                _tool(Icons.flip_to_back_rounded, _backSelected),
                _tool(
                  Icons.delete_outline_rounded,
                  _deleteSelected,
                  color: AuthColors.error,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tool(IconData icon, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Icon(icon, size: 22, color: color ?? AuthColors.ink),
      ),
    );
  }
}

/// Read-only miniature of a saved outfit's collage, used on cards and the
/// detail page. Renders each item at its saved position/scale/rotation.
class OutfitCollagePreview extends StatelessWidget {
  final List<OutfitLayoutItem> items;
  final double radius;

  const OutfitCollagePreview({super.key, required this.items, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: kOutfitCanvasWidth / kOutfitCanvasHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final sorted = [...items]..sort((a, b) => a.zIndex.compareTo(b.zIndex));

          return Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Stack(
              children: sorted.map((layoutItem) {
                final size = kOutfitItemBaseSize *
                    layoutItem.scale *
                    (w / kOutfitCanvasWidth);
                return Positioned(
                  left: layoutItem.x * w - size / 2,
                  top: layoutItem.y * h - size / 2,
                  width: size,
                  height: size,
                  child: Transform.rotate(
                    angle: layoutItem.rotation,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(size * 0.12),
                        boxShadow: [
                          BoxShadow(
                            color: AuthColors.violetGlow.withValues(alpha: 0.18),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(size * 0.1),
                        child: CachedNetworkImage(
                          imageUrl: layoutItem.item.imageUrl,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}