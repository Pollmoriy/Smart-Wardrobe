import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/outfits/data/models/outfit_item_placement.dart';
import 'package:mm/features/outfits/presentation/bloc/outfit_bloc.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_arrange_canvas.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';
import 'package:mm/features/wardrobe/presentation/bloc/wardrobe_bloc/wardrobe_bloc.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show kClothingSeasons, isCutoutImage;

const kOutfitOccasions = [
  'Everyday',
  'Work',
  'Date Night',
  'Party',
  'Sport',
  'Travel',
];

const kOutfitStyles = [
  'Minimalist',
  'Streetwear',
  'Romantic',
  'Casual',
  'Boho',
  'Glam',
  'Y2K',
  'Vintage',
  'Old Money',
  'Sport',
];

class AiOutfitPage extends StatefulWidget {
  final String userId;
  const AiOutfitPage({super.key, required this.userId});

  @override
  State<AiOutfitPage> createState() => _AiOutfitPageState();
}

class _AiOutfitPageState extends State<AiOutfitPage> {
  String? _occasion;
  String? _style;
  String? _season;
  String? _anchorItemId;
  List<OutfitItemPlacement> _placements = [];

  void _generate() {
    final wardrobeState = context.read<WardrobeBloc>().state;
    if (wardrobeState is! WardrobeLoadedState ||
        wardrobeState.clothingItems.isEmpty) {
      showAuthError(context, 'Add some items to your closet first');
      return;
    }

    final anchorIndex = _anchorItemId == null
        ? null
        : wardrobeState.clothingItems
        .indexWhere((item) => item.id == _anchorItemId);

    context.read<OutfitBloc>().add(
      OutfitSuggestAiEvent(
        wardrobeItems: wardrobeState.clothingItems,
        occasion: _occasion ?? 'Everyday',
        style: _style ?? 'Casual',
        season: _season ?? 'All Season',
        anchorItemIndex:
        (anchorIndex != null && anchorIndex >= 0) ? anchorIndex : null,
      ),
    );
  }

  Future<ClothingItemEntity?> _pickItemToAdd(List<String> excludeIds) async {
    final wardrobeState = context.read<WardrobeBloc>().state;
    if (wardrobeState is! WardrobeLoadedState) return null;
    final available = wardrobeState.clothingItems
        .where((i) => !excludeIds.contains(i.id))
        .toList();
    return showOutfitItemPickerSheet(context, available);
  }

  /// Leaves the arrange step: reload outfits so the stale suggestion is
  /// dropped (the bloc listener closes this page once they are loaded).
  void _startOver() {
    context.read<OutfitBloc>().add(OutfitLoadEvent(userId: widget.userId));
  }

  @override
  Widget build(BuildContext context) {
    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: BlocConsumer<OutfitBloc, OutfitState>(
            listener: (context, state) {
              if (state is OutfitErrorState) {
                showAuthError(context, state.message);
              } else if (state is OutfitLoadedState) {
                Navigator.pop(context);
              }
            },
            builder: (context, state) {
              if (state is OutfitAiSuggestingState) return _buildLoading();
              if (state is OutfitLoadingState) {
                return _buildLoading(
                  title: 'One moment…',
                  subtitle: 'Almost done',
                );
              }
              if (state is OutfitAiSuggestedState) return _buildArrange(state);
              return _buildForm();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLoading({
    String title = 'Styling your look…',
    String subtitle = 'Picking pieces that go together',
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const OutfitPulseOrb(),
          const SizedBox(height: 8),
          Text(title, style: AuthText.headline.copyWith(fontSize: 28)),
          const SizedBox(height: 8),
          Text(subtitle, style: AuthText.subtitle),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: AuthFadeIn(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutfitPageHeader(
              eyebrow: 'AI Stylist',
              title: 'Style me',
              onBack: () => Navigator.pop(context),
            ),
            const SizedBox(height: 20),
            GlassPanel(
              radius: 30,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OutfitSectionLabel('Occasion'),
                  OutfitChipWrap(
                    options: kOutfitOccasions,
                    selected: _occasion,
                    onSelected: (v) => setState(() => _occasion = v),
                  ),
                  const SizedBox(height: 22),
                  const OutfitSectionLabel('Style'),
                  OutfitChipWrap(
                    options: kOutfitStyles,
                    selected: _style,
                    onSelected: (v) => setState(() => _style = v),
                  ),
                  const SizedBox(height: 22),
                  const OutfitSectionLabel('Season'),
                  OutfitChipWrap(
                    options: kClothingSeasons,
                    selected: _season,
                    onSelected: (v) => setState(() => _season = v),
                  ),
                  const SizedBox(height: 22),
                  const OutfitSectionLabel('Build around (optional)'),
                  BlocBuilder<WardrobeBloc, WardrobeState>(
                    builder: (context, state) {
                      if (state is! WardrobeLoadedState ||
                          state.clothingItems.isEmpty) {
                        return const Text(
                          'Add items to your closet first',
                          style: TextStyle(color: AuthColors.muted),
                        );
                      }
                      final anchor = _anchorItemId == null
                          ? null
                          : state.clothingItems
                          .where((i) => i.id == _anchorItemId)
                          .firstOrNull;
                      return _AnchorTile(
                        item: anchor,
                        onPick: () async {
                          final picked = await showOutfitItemPickerSheet(
                            context,
                            state.clothingItems,
                          );
                          if (picked != null) {
                            setState(() => _anchorItemId = picked.id);
                          }
                        },
                        onClear: () => setState(() => _anchorItemId = null),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            AuthPrimaryButton(
              label: 'Generate outfit',
              loading: false,
              onPressed: _generate,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArrange(OutfitAiSuggestedState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: AuthFadeIn(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutfitPageHeader(
              eyebrow: 'Your look',
              title: 'Arrange it',
              onBack: _startOver,
            ),
            const SizedBox(height: 18),
            if (state.items.isEmpty)
              GlassPanel(
                radius: 26,
                padding: const EdgeInsets.all(20),
                child: const Text(
                  'The AI couldn\'t find a good match this time. Try regenerating.',
                  style: TextStyle(color: AuthColors.muted, height: 1.4),
                ),
              )
            else
              OutfitArrangeCanvas(
                initialItems: state.items,
                onChanged: (placements) => _placements = placements,
                onRequestAddItem: () =>
                    _pickItemToAdd(_placements.map((p) => p.itemId).toList()),
              ),
            const SizedBox(height: 16),
            GlassPanel(
              radius: 26,
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: AuthColors.violetGlow,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      state.explanation.isEmpty
                          ? 'A coordinated pick for your occasion and style.'
                          : state.explanation,
                      style: const TextStyle(
                        fontStyle: FontStyle.italic,
                        fontSize: 13.5,
                        height: 1.45,
                        color: AuthColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutfitGlassButton(
                    label: 'Regenerate',
                    icon: Icons.refresh_rounded,
                    onTap: _generate,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Opacity(
                    opacity: state.items.isEmpty ? 0.4 : 1,
                    child: IgnorePointer(
                      ignoring: state.items.isEmpty,
                      child: AuthPrimaryButton(
                        label: 'Save outfit',
                        loading: false,
                        onPressed: () {
                          context.read<OutfitBloc>().add(
                            OutfitSaveEvent(
                              userId: widget.userId,
                              occasion: state.occasion,
                              style: state.style,
                              season: state.season,
                              aiExplanation: state.explanation,
                              placements: _placements,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnchorTile extends StatelessWidget {
  final ClothingItemEntity? item;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _AnchorTile({
    required this.item,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPick,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: outfitGlass(radius: 22),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: item == null
                  ? Container(
                width: 52,
                height: 52,
                color: AuthColors.ink.withValues(alpha: 0.06),
                child: const Icon(
                  Icons.add_rounded,
                  color: AuthColors.ink,
                  size: 26,
                ),
              )
                  : ColoredBox(
                color: Colors.white,
                child: CachedNetworkImage(
                  imageUrl: item!.imageUrl,
                  width: 52,
                  height: 52,
                  fit: isCutoutImage(item!.imageUrl)
                      ? BoxFit.contain
                      : BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item?.name ?? 'Choose an item',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item == null
                        ? 'The outfit will include it'
                        : item!.category,
                    style: const TextStyle(fontSize: 12, color: AuthColors.muted),
                  ),
                ],
              ),
            ),
            if (item != null)
              IconButton(
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: AuthColors.muted,
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AuthColors.muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}