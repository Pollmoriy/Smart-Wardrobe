import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/outfits/data/models/outfit_item_placement.dart';
import 'package:mm/features/outfits/presentation/bloc/outfit_bloc.dart';
import 'package:mm/features/outfits/presentation/pages/ai_outfit_page.dart'
    show kOutfitOccasions, kOutfitStyles;
import 'package:mm/features/outfits/presentation/widgets/outfit_arrange_canvas.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_item_picker.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/wardrobe/data/models/clothing_item_model.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';
import 'package:mm/features/wardrobe/presentation/bloc/wardrobe_bloc/wardrobe_bloc.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show kClothingSeasons;

class ManualOutfitPage extends StatefulWidget {
  final String userId;
  const ManualOutfitPage({super.key, required this.userId});

  @override
  State<ManualOutfitPage> createState() => _ManualOutfitPageState();
}

class _ManualOutfitPageState extends State<ManualOutfitPage> {
  final Set<String> _selectedIds = {};
  String? _occasion;
  String? _style;
  String? _season;
  bool _isArranging = false;
  List<OutfitItemPlacement> _placements = [];

  @override
  void initState() {
    super.initState();
    context.read<WardrobeBloc>().add(
      WardrobeLoadWardrobeItemsEvent(userId: widget.userId),
    );
  }

  void _save() {
    if (_selectedIds.isEmpty) {
      showAuthError(context, 'Pick at least one item');
      return;
    }
    context.read<OutfitBloc>().add(
      OutfitSaveEvent(
        userId: widget.userId,
        occasion: _occasion,
        style: _style,
        season: _season,
        placements: _placements,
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

  @override
  Widget build(BuildContext context) {
    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: BlocListener<OutfitBloc, OutfitState>(
            listener: (context, state) {
              if (state is OutfitErrorState) {
                showAuthError(context, state.message);
              } else if (state is OutfitLoadedState) {
                Navigator.pop(context);
              }
            },
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: OutfitPageHeader(
                    eyebrow: _isArranging ? 'Step 2 / 2' : 'Step 1 / 2',
                    title: _isArranging ? 'Arrange look' : 'Build manually',
                    onBack: () {
                      if (_isArranging) {
                        setState(() => _isArranging = false);
                      } else {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ),
                Expanded(
                  child: BlocBuilder<WardrobeBloc, WardrobeState>(
                    builder: (context, state) {
                      if (state is WardrobeLoadingState) {
                        return const Center(
                          child: CircularProgressIndicator(color: AuthColors.ink),
                        );
                      }
                      if (state is! WardrobeLoadedState ||
                          state.clothingItems.isEmpty) {
                        return const OutfitEmptyState(
                          icon: Icons.checkroom_rounded,
                          title: 'Closet is empty',
                          subtitle: 'Add items to your closet first.',
                        );
                      }

                      if (_isArranging) {
                        final selectedItems = state.clothingItems
                            .where((i) => _selectedIds.contains(i.id))
                            .toList();
                        return _buildArrangeStep(selectedItems);
                      }
                      return _buildSelectStep(state.clothingItems);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectStep(List<ClothingItemModel> allItems) {
    final count = _selectedIds.length;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: AuthFadeIn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassPanel(
                    radius: 30,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const OutfitSectionLabel('Occasion (optional)'),
                        OutfitChipWrap(
                          options: kOutfitOccasions,
                          selected: _occasion,
                          onSelected: (v) =>
                              setState(() => _occasion = _occasion == v ? null : v),
                        ),
                        const SizedBox(height: 20),
                        const OutfitSectionLabel('Style (optional)'),
                        OutfitChipWrap(
                          options: kOutfitStyles,
                          selected: _style,
                          onSelected: (v) =>
                              setState(() => _style = _style == v ? null : v),
                        ),
                        const SizedBox(height: 20),
                        const OutfitSectionLabel('Season (optional)'),
                        OutfitChipWrap(
                          options: kClothingSeasons,
                          selected: _season,
                          onSelected: (v) =>
                              setState(() => _season = _season == v ? null : v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  GlassPanel(
                    radius: 30,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        OutfitSectionLabel(
                          count == 0 ? 'Select items' : 'Select items · $count chosen',
                        ),
                        OutfitItemPicker(
                          items: allItems,
                          selectedIds: _selectedIds,
                          onTap: (item) => setState(() {
                            _selectedIds.contains(item.id)
                                ? _selectedIds.remove(item.id)
                                : _selectedIds.add(item.id);
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: count == 0 ? 0.4 : 1,
            child: IgnorePointer(
              ignoring: count == 0,
              child: AuthPrimaryButton(
                label: count == 0 ? 'Continue' : 'Continue ($count)',
                loading: false,
                onPressed: () => setState(() => _isArranging = true),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildArrangeStep(List<ClothingItemModel> selectedItems) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: AuthFadeIn(
              child: OutfitArrangeCanvas(
                initialItems: selectedItems,
                onChanged: (placements) => _placements = placements,
                onRequestAddItem: () =>
                    _pickItemToAdd(_placements.map((p) => p.itemId).toList()),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
          child: AuthPrimaryButton(
            label: 'Save outfit',
            loading: false,
            onPressed: _save,
          ),
        ),
      ],
    );
  }
}