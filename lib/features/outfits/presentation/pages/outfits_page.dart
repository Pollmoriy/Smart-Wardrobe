import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/outfits/data/models/outfit_model.dart';
import 'package:mm/features/outfits/presentation/bloc/outfit_bloc.dart';
import 'package:mm/features/outfits/presentation/pages/ai_outfit_page.dart';
import 'package:mm/features/outfits/presentation/pages/manual_outfit_page.dart';
import 'package:mm/features/outfits/presentation/pages/outfit_detail_page.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_arrange_canvas.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show GlassChoiceChip;
import '../../../../injection_container.dart';

enum _SortMode { newest, favoritesFirst }

class OutfitsPage extends StatelessWidget {
  const OutfitsPage({super.key});

  String get _userId => Supabase.instance.client.auth.currentUser!.id;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OutfitBloc>()..add(OutfitLoadEvent(userId: _userId)),
      child: _OutfitsView(userId: _userId),
    );
  }
}

class _OutfitsView extends StatefulWidget {
  final String userId;
  const _OutfitsView({required this.userId});

  @override
  State<_OutfitsView> createState() => _OutfitsViewState();
}

class _OutfitsViewState extends State<_OutfitsView> {
  String _selectedFilter = 'All';
  _SortMode _sortMode = _SortMode.newest;
  List<OutfitModel>? _cache;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<OutfitBloc, OutfitState>(
          builder: (context, state) {
            if (state is OutfitLoadedState) _cache = state.outfits;
            final outfits = _cache;

            Widget body;
            if (outfits == null) {
              body = state is OutfitErrorState
                  ? OutfitEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Oops!',
                subtitle: state.message,
              )
                  : const OutfitSkeleton();
            } else if (outfits.isEmpty) {
              body = OutfitEmptyState(
                icon: Icons.auto_awesome_rounded,
                title: 'No outfits yet',
                subtitle: 'Let the AI stylist build your first look, or put one together yourself.',
                actionLabel: 'Create outfit',
                onAction: () => _showCreateSheet(context),
              );
            } else {
              body = _buildLoaded(outfits);
            }

            return Column(
              children: [
                _buildHeader(context, outfits?.length),
                Expanded(child: body),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoaded(List<OutfitModel> all) {
    final occasions = <String>{
      ...all.map((o) => o.occasion).whereType<String>(),
    }.toList();
    final filterOptions = ['All', 'Favorites', ...occasions];
    final filter = filterOptions.contains(_selectedFilter) ? _selectedFilter : 'All';

    var filtered = filter == 'All'
        ? all
        : filter == 'Favorites'
        ? all.where((o) => o.isFavorite).toList()
        : all.where((o) => o.occasion == filter).toList();

    if (_sortMode == _SortMode.favoritesFirst) {
      filtered = [
        ...filtered.where((o) => o.isFavorite),
        ...filtered.where((o) => !o.isFavorite),
      ];
    }

    return Column(
      children: [
        SizedBox(
          height: 58,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            itemCount: filterOptions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final option = filterOptions[index];
              return GlassChoiceChip(
                label: option,
                icon: option == 'Favorites' ? Icons.favorite_rounded : null,
                selected: option == filter,
                onTap: () => setState(() => _selectedFilter = option),
              );
            },
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? OutfitEmptyState(
            icon: Icons.search_off_rounded,
            title: 'Nothing here',
            subtitle: 'No outfits in "$filter" yet.',
            actionLabel: 'Show all',
            onAction: () => setState(() => _selectedFilter = 'All'),
          )
              : GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.66,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, index) => OutfitAppear(
              key: ValueKey(filtered[index].id),
              index: index,
              child: _OutfitCard(
                outfit: filtered[index],
                userId: widget.userId,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, int? count) {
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
                  'MY LOOKS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.8,
                    color: AuthColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text('Outfits', style: AuthText.headline.copyWith(fontSize: 38)),
              ],
            ),
          ),
          if (count != null)
            Padding(
              padding: const EdgeInsets.only(right: 12, bottom: 14),
              child: Text(
                '$count ${count == 1 ? 'look' : 'looks'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.muted,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6, right: 10),
            child: PopupMenuButton<_SortMode>(
              onSelected: (mode) => setState(() => _sortMode = mode),
              color: Colors.white,
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _SortMode.newest,
                  child: Text(
                    'Newest first',
                    style: TextStyle(
                      fontWeight: _sortMode == _SortMode.newest
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: _SortMode.favoritesFirst,
                  child: Text(
                    'Favorites first',
                    style: TextStyle(
                      fontWeight: _sortMode == _SortMode.favoritesFirst
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
              child: Container(
                width: 48,
                height: 48,
                decoration: outfitGlass(radius: 18),
                child: const Icon(Icons.sort_rounded, size: 22, color: AuthColors.ink),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: OutfitGlossyButton(
              icon: Icons.add_rounded,
              onTap: () => _showCreateSheet(context),
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateSheet(BuildContext context) {
    final bloc = context.read<OutfitBloc>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(12),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const OutfitSheetHandle(),
                const SizedBox(height: 18),
                const Text(
                  'New outfit',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 18),
                _CreateTile(
                  icon: Icons.auto_awesome_rounded,
                  title: 'AI Stylist',
                  subtitle: 'Tell us the vibe, we pick the pieces',
                  featured: true,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: bloc,
                          child: AiOutfitPage(userId: widget.userId),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _CreateTile(
                  icon: Icons.checkroom_rounded,
                  title: 'Build manually',
                  subtitle: 'Pick and arrange the pieces yourself',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: bloc,
                          child: ManualOutfitPage(userId: widget.userId),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool featured;
  final VoidCallback onTap;

  const _CreateTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.featured = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = featured ? Colors.white : AuthColors.ink;
    return OutfitPressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: featured
            ? BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
          ),
          boxShadow: [
            BoxShadow(
              color: AuthColors.violetGlow.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(-4, 10),
            ),
            BoxShadow(
              color: AuthColors.pinkGlow.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(4, 10),
            ),
          ],
        )
            : outfitGlass(radius: 24),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: featured
                    ? Colors.white.withValues(alpha: 0.14)
                    : AuthColors.ink.withValues(alpha: 0.06),
              ),
              child: Icon(icon, color: fg, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: fg.withValues(alpha: featured ? 0.7 : 0.55),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: fg.withValues(alpha: 0.7)),
          ],
        ),
      ),
    );
  }
}

class _OutfitCard extends StatelessWidget {
  final OutfitModel outfit;
  final String userId;
  const _OutfitCard({required this.outfit, required this.userId});

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (outfit.style != null) outfit.style!,
      '${outfit.items.length} ${outfit.items.length == 1 ? 'piece' : 'pieces'}',
    ].join(' · ');

    return OutfitPressable(
      onTap: () {
        final bloc = context.read<OutfitBloc>();
        final state = bloc.state;
        final allOutfits = state is OutfitLoadedState ? state.outfits : <OutfitModel>[];
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: bloc,
              child: OutfitDetailPage(
                userId: userId,
                outfit: outfit,
                allOutfits: allOutfits,
              ),
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
          boxShadow: const [
            BoxShadow(color: Color(0x1A5B3FA0), blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Center(
                      child: OutfitCollagePreview(items: outfit.items, radius: 20),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: OutfitHeartButton(
                      isFavorite: outfit.isFavorite,
                      onTap: () {
                        context.read<OutfitBloc>().add(
                          OutfitToggleFavoriteEvent(
                            userId: outfit.userId,
                            outfitId: outfit.id,
                            isFavorite: !outfit.isFavorite,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    outfit.occasion ?? 'Outfit',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AuthColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}