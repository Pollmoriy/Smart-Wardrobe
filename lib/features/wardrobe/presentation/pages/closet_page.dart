import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';
import 'package:mm/features/wardrobe/presentation/bloc/wardrobe_bloc/wardrobe_bloc.dart';
import 'package:mm/features/wardrobe/presentation/pages/clothing_detail_page.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart';
import '../../../../injection_container.dart';
import 'add_cloth_page.dart';

class ClosetPage extends StatelessWidget {
  const ClosetPage({super.key});

  String get _userId => Supabase.instance.client.auth.currentUser!.id;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
      sl<WardrobeBloc>()..add(WardrobeLoadWardrobeItemsEvent(userId: _userId)),
      child: _ClosetView(userId: _userId),
    );
  }
}

const _kSorts = ['Default', 'A → Z', 'Z → A', 'Favorites first'];

String _groupOf(String category) => groupForCategory(category) ?? 'Other';

Color? _swatch(String? name) {
  if (name == null) return null;
  for (final c in kClothingColors) {
    if (c['name'] == name) return c['swatch'] as Color;
  }
  return null;
}

BoxDecoration _glassDecoration({double radius = 18}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  color: Colors.white.withValues(alpha: 0.72),
  border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
  boxShadow: const [
    BoxShadow(color: Color(0x145B3FA0), blurRadius: 18, offset: Offset(0, 8)),
  ],
);

class _ClosetView extends StatefulWidget {
  final String userId;
  const _ClosetView({required this.userId});

  @override
  State<_ClosetView> createState() => _ClosetViewState();
}

class _ClosetViewState extends State<_ClosetView> {
  final _searchController = TextEditingController();
  String _tab = 'All';
  String _query = '';
  String? _color;
  String? _season;
  String _sort = 'Default';
  int _cols = 2;

  // Last loaded items: keeps the grid on screen while refreshing.
  List<ClothingItemEntity>? _cache;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _advancedCount =>
      (_color != null ? 1 : 0) +
          (_season != null ? 1 : 0) +
          (_sort != 'Default' ? 1 : 0);

  void _clearAdvanced() => setState(() {
    _color = null;
    _season = null;
    _sort = 'Default';
  });

  void _clearEverything() {
    _searchController.clear();
    setState(() {
      _query = '';
      _tab = 'All';
      _color = null;
      _season = null;
      _sort = 'Default';
    });
  }

  List<ClothingItemEntity> _filtered(List<ClothingItemEntity> all, String tab) {
    var list = all.where((e) {
      if (tab == 'Favorites' && !e.isFavorite) return false;
      if (tab != 'All' && tab != 'Favorites' && _groupOf(e.category) != tab) {
        return false;
      }
      if (_color != null && e.color != _color) return false;
      if (_season != null && e.season != _season) return false;
      if (_query.isNotEmpty) {
        final hay =
        '${e.name} ${e.category} ${e.color ?? ''} ${e.season ?? ''}'
            .toLowerCase();
        if (!hay.contains(_query.toLowerCase())) return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case 'A → Z':
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case 'Z → A':
        list.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
      case 'Favorites first':
        list = [
          ...list.where((e) => e.isFavorite),
          ...list.where((e) => !e.isFavorite),
        ];
    }
    return list;
  }

  Future<void> _refresh() async {
    final bloc = context.read<WardrobeBloc>();
    bloc.add(WardrobeLoadWardrobeItemsEvent(userId: widget.userId));
    await bloc.stream
        .firstWhere((s) => s is! WardrobeLoadingState)
        .timeout(const Duration(seconds: 8), onTimeout: () => bloc.state);
  }

  void _openAdd() {
    final bloc = context.read<WardrobeBloc>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: AddClothPage(userId: widget.userId),
        ),
      ),
    );
  }

  void _openDetail(ClothingItemEntity item) {
    final bloc = context.read<WardrobeBloc>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: ClothingDetailPage(userId: widget.userId, item: item),
        ),
      ),
    );
  }

  void _toggleFavorite(ClothingItemEntity item) {
    context.read<WardrobeBloc>().add(
      WardrobeToggleFavoriteEvent(
        userId: widget.userId,
        itemId: item.id,
        isFavorite: !item.isFavorite,
      ),
    );
  }

  void _confirmDelete(String itemId) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Remove item?',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
        content: const Text(
          'This will permanently remove it from your closet.',
          style: TextStyle(color: AuthColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AuthColors.muted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<WardrobeBloc>().add(
                WardrobeDeleteClothingItemEvent(
                  userId: widget.userId,
                  itemId: itemId,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AuthColors.ink,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: const Text('Remove', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showItemActions(ClothingItemEntity item) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(12),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetHandle(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: CachedNetworkImage(
                        imageUrl: item.imageUrl,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AuthColors.ink,
                            ),
                          ),
                          Text(
                            item.category,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AuthColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ActionRow(
                  icon: Icons.open_in_full_rounded,
                  label: 'Open',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _openDetail(item);
                  },
                ),
                _ActionRow(
                  icon: item.isFavorite
                      ? Icons.favorite_border_rounded
                      : Icons.favorite_rounded,
                  label: item.isFavorite
                      ? 'Remove from favorites'
                      : 'Add to favorites',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _toggleFavorite(item);
                  },
                ),
                _ActionRow(
                  icon: Icons.delete_outline_rounded,
                  label: 'Remove from closet',
                  danger: true,
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _confirmDelete(item.id);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFilters() {
    var color = _color;
    var season = _season;
    var sort = _sort;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.all(12),
          child: GlassPanel(
            radius: 30,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(child: _SheetHandle()),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Filters & sort',
                            style: TextStyle(
                              fontFamily: 'serif',
                              fontSize: 26,
                              fontWeight: FontWeight.w600,
                              color: AuthColors.ink,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setS(() {
                            color = null;
                            season = null;
                            sort = 'Default';
                          }),
                          child: const Text(
                            'Reset',
                            style: TextStyle(
                              color: AuthColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const _SheetLabel('SORT BY'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _kSorts
                          .map(
                            (s) => _GlassChip(
                          label: s,
                          selected: sort == s,
                          onTap: () => setS(() => sort = s),
                        ),
                      )
                          .toList(),
                    ),
                    const SizedBox(height: 20),
                    const _SheetLabel('COLOR'),
                    Wrap(
                      spacing: 14,
                      runSpacing: 12,
                      children: kClothingColors.map((c) {
                        final name = c['name'] as String;
                        final sw = c['swatch'] as Color;
                        final sel = color == name;
                        return GestureDetector(
                          onTap: () => setS(() => color = sel ? null : name),
                          child: SizedBox(
                            width: 46,
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: sw,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: sel
                                          ? AuthColors.ink
                                          : Colors.black
                                          .withValues(alpha: 0.12),
                                      width: sel ? 2.5 : 1,
                                    ),
                                  ),
                                  child: sel
                                      ? Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: sw.computeLuminance() > 0.6
                                        ? AuthColors.ink
                                        : Colors.white,
                                  )
                                      : null,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AuthColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    const _SheetLabel('SEASON'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kClothingSeasons
                          .map(
                            (s) => _GlassChip(
                          label: s,
                          icon: seasonIcon(s),
                          selected: season == s,
                          onTap: () =>
                              setS(() => season = season == s ? null : s),
                        ),
                      )
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                    AuthPrimaryButton(
                      label: 'Apply',
                      loading: false,
                      onPressed: () {
                        setState(() {
                          _color = color;
                          _season = season;
                          _sort = sort;
                        });
                        Navigator.pop(sheetCtx);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<WardrobeBloc, WardrobeState>(
          builder: (context, state) {
            if (state is WardrobeLoadedState) _cache = state.clothingItems;
            final items = _cache;

            Widget body;
            if (items == null) {
              body = state is WardrobeErrorState
                  ? _EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Oops!',
                subtitle: state.message,
                actionLabel: 'Try again',
                onAction: _refresh,
              )
                  : _SkeletonGrid(cols: _cols);
            } else if (items.isEmpty) {
              body = _EmptyState(
                icon: Icons.checkroom_rounded,
                title: 'Your closet is empty',
                subtitle: 'Add your first piece and start building outfits.',
                actionLabel: 'Add first item',
                onAction: _openAdd,
              );
            } else {
              body = _buildLoaded(items);
            }

            return Column(
              children: [
                _buildHeader(items?.length),
                Expanded(child: body),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(int? count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MY WARDROBE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.8,
                    color: AuthColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text('Closet', style: AuthText.headline.copyWith(fontSize: 38)),
              ],
            ),
          ),
          if (count != null)
            Padding(
              padding: const EdgeInsets.only(right: 14, bottom: 14),
              child: Text(
                '$count ${count == 1 ? 'piece' : 'pieces'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.muted,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _AddButton(onTap: _openAdd),
          ),
        ],
      ),
    );
  }

  Widget _buildLoaded(List<ClothingItemEntity> all) {
    final groupCounts = <String, int>{};
    for (final e in all) {
      final g = _groupOf(e.category);
      groupCounts[g] = (groupCounts[g] ?? 0) + 1;
    }
    final groups =
    kClothingCategoryGroups.keys.where(groupCounts.containsKey).toList();
    final favCount = all.where((e) => e.isFavorite).length;
    final tab = (_tab == 'All' || _tab == 'Favorites' || groups.contains(_tab))
        ? _tab
        : 'All';
    final shown = _filtered(all, tab);
    final hasFilters = _advancedCount > 0 || _query.isNotEmpty;

    return Column(
      children: [
        // Search + filter + view toggle
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v.trim()),
                    cursorColor: AuthColors.ink,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 15, color: AuthColors.ink),
                    decoration: InputDecoration(
                      hintText: 'Search your closet',
                      hintStyle: TextStyle(
                        color: AuthColors.muted.withValues(alpha: 0.7),
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AuthColors.muted,
                        size: 22,
                      ),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AuthColors.muted,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.72),
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Colors.white),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide:
                        const BorderSide(color: AuthColors.ink, width: 1.3),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _SquareButton(
                icon: Icons.tune_rounded,
                badge: _advancedCount,
                onTap: _openFilters,
              ),
              const SizedBox(width: 10),
              _SquareButton(
                icon: _cols == 2
                    ? Icons.grid_view_rounded
                    : Icons.view_module_rounded,
                onTap: () => setState(() => _cols = _cols == 2 ? 3 : 2),
              ),
            ],
          ),
        ),

        // Category chips
        SizedBox(
          height: 58,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            children: [
              _GlassChip(
                label: 'All',
                count: all.length,
                selected: tab == 'All',
                onTap: () => setState(() => _tab = 'All'),
              ),
              const SizedBox(width: 8),
              _GlassChip(
                label: 'Favorites',
                icon: Icons.favorite_rounded,
                count: favCount,
                selected: tab == 'Favorites',
                onTap: () => setState(() => _tab = 'Favorites'),
              ),
              for (final g in groups) ...[
                const SizedBox(width: 8),
                _GlassChip(
                  label: g,
                  count: groupCounts[g],
                  selected: tab == g,
                  onTap: () => setState(() => _tab = g),
                ),
              ],
            ],
          ),
        ),

        // Active filters summary
        if (hasFilters)
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              children: [
                Center(
                  child: Text(
                    '${shown.length} of ${all.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AuthColors.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (_color != null)
                  _RemovableChip(
                    label: _color!,
                    onRemove: () => setState(() => _color = null),
                  ),
                if (_season != null)
                  _RemovableChip(
                    label: _season!,
                    onRemove: () => setState(() => _season = null),
                  ),
                if (_sort != 'Default')
                  _RemovableChip(
                    label: _sort,
                    onRemove: () => setState(() => _sort = 'Default'),
                  ),
                if (_advancedCount > 1)
                  Center(
                    child: GestureDetector(
                      onTap: _clearAdvanced,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'Clear all',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AuthColors.ink,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

        // Grid
        Expanded(
          child: shown.isEmpty
              ? _EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Nothing found',
            subtitle: 'Try another search or loosen the filters.',
            actionLabel: 'Clear filters',
            onAction: _clearEverything,
          )
              : RefreshIndicator(
            color: AuthColors.ink,
            backgroundColor: Colors.white,
            onRefresh: _refresh,
            child: GridView.builder(
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _cols,
                childAspectRatio: _cols == 2 ? 0.74 : 0.62,
                crossAxisSpacing: _cols == 2 ? 14 : 10,
                mainAxisSpacing: _cols == 2 ? 14 : 10,
              ),
              itemCount: shown.length,
              itemBuilder: (context, index) {
                final item = shown[index];
                return _Appear(
                  key: ValueKey('${item.id}-$_cols'),
                  index: index,
                  child: _ClosetCard(
                    item: item,
                    compact: _cols == 3,
                    onTap: () => _openDetail(item),
                    onLongPress: () => _showItemActions(item),
                    onToggleFavorite: () => _toggleFavorite(item),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── widgets ─────────────────────────

class _ClosetCard extends StatelessWidget {
  final ClothingItemEntity item;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleFavorite;

  const _ClosetCard({
    required this.item,
    required this.compact,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final swatch = _swatch(item.color);
    return _Pressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: EdgeInsets.all(compact ? 5 : 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(compact ? 18 : 24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.95),
            width: 1.2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A5B3FA0),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(compact ? 14 : 19),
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
                        placeholder: (context, url) => Container(
                          color: AuthColors.lilac.withValues(alpha: 0.25),
                          child: const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: AuthColors.muted,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: AuthColors.lilac.withValues(alpha: 0.25),
                          child: const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: AuthColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: compact ? 6 : 8,
                      right: compact ? 6 : 8,
                      child: _HeartButton(
                        isFavorite: item.isFavorite,
                        size: compact ? 28 : 32,
                        onTap: onToggleFavorite,
                      ),
                    ),
                    if (swatch != null)
                      Positioned(
                        left: compact ? 6 : 8,
                        bottom: compact ? 6 : 8,
                        child: Container(
                          width: compact ? 14 : 18,
                          height: compact ? 14 : 18,
                          decoration: BoxDecoration(
                            color: swatch,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(color: Color(0x33000000), blurRadius: 4),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(6, 8, 6, compact ? 4 : 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 12 : 14,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AuthColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeartButton extends StatelessWidget {
  final bool isFavorite;
  final double size;
  final VoidCallback onTap;

  const _HeartButton({
    required this.isFavorite,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.88),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 8),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: Icon(
            isFavorite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            key: ValueKey(isFavorite),
            size: size * 0.5,
            color: isFavorite
                ? AuthColors.pinkGlow
                : AuthColors.ink.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }
}

/// Small "press" effect: card shrinks slightly while held.
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _Pressable({required this.child, required this.onTap, this.onLongPress});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Fade + slide-up entrance with a small stagger by index.
class _Appear extends StatelessWidget {
  final int index;
  final Widget child;

  const _Appear({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (index % 8) * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

class _GlassChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  final IconData? icon;

  const _GlassChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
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
        padding: const EdgeInsets.symmetric(horizontal: 14),
        height: 38,
        decoration: selected
            ? BoxDecoration(
          borderRadius: BorderRadius.circular(19),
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
        )
            : _glassDecoration(radius: 19),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: fg),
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
            if (count != null) ...[
              const SizedBox(width: 6),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: fg.withValues(alpha: 0.55),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RemovableChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _RemovableChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onRemove,
        child: Container(
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: _glassDecoration(radius: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.close_rounded, size: 14, color: AuthColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final int badge;

  const _SquareButton({required this.icon, required this.onTap, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: _glassDecoration(radius: 18),
              child: Center(child: Icon(icon, size: 22, color: AuthColors.ink)),
            ),
            if (badge > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AuthColors.ink,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Text(
                    '$badge',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: AuthColors.violetGlow.withValues(alpha: 0.45),
              blurRadius: 18,
              offset: const Offset(-4, 8),
            ),
            BoxShadow(
              color: AuthColors.pinkGlow.withValues(alpha: 0.4),
              blurRadius: 18,
              offset: const Offset(4, 8),
            ),
          ],
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
        child: GlassPanel(
          radius: 32,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AuthColors.ink,
                  boxShadow: [
                    BoxShadow(
                      color: AuthColors.violetGlow.withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AuthText.subtitle,
              ),
              const SizedBox(height: 22),
              AuthPrimaryButton(
                label: actionLabel,
                loading: false,
                onPressed: onAction,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonGrid extends StatefulWidget {
  final int cols;
  const _SkeletonGrid({required this.cols});

  @override
  State<_SkeletonGrid> createState() => _SkeletonGridState();
}

class _SkeletonGridState extends State<_SkeletonGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final o = 0.35 + 0.3 * _c.value;
        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.74,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemCount: 6,
          itemBuilder: (_, __) => Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: o),
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        );
      },
    );
  }
}

class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 4,
    decoration: BoxDecoration(
      color: AuthColors.ink.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

class _SheetLabel extends StatelessWidget {
  final String text;
  const _SheetLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.3,
        color: AuthColors.muted,
      ),
    ),
  );
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AuthColors.error : AuthColors.ink;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}