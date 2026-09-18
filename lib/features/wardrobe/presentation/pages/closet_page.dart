import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/core/theme/app_theme.dart';
import 'package:mm/features/wardrobe/presentation/bloc/wardrobe_bloc/wardrobe_bloc.dart';
import '../../../../injection_container.dart';
import 'add_cloth_page.dart';
import 'package:mm/features/wardrobe/presentation/pages/clothing_detail_page.dart';

class ClosetPage extends StatelessWidget {
  const ClosetPage({super.key});

  String get _userId => Supabase.instance.client.auth.currentUser!.id;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
      sl<WardrobeBloc>()
        ..add(WardrobeLoadWardrobeItemsEvent(userId: _userId)),
      child: _ClosetView(userId: _userId),
    );
  }
}

class _ClosetView extends StatefulWidget {
  final String userId;
  const _ClosetView({required this.userId});

  @override
  State<_ClosetView> createState() => _ClosetViewState();
}

class _ClosetViewState extends State<_ClosetView> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: BlocBuilder<WardrobeBloc, WardrobeState>(
                builder: (context, state) {
                  if (state is WardrobeLoadingState) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryColor,
                      ),
                    );
                  } else if (state is WardrobeErrorState) {
                    return _buildEmptyState(
                      icon: Icons.error_outline,
                      title: "Oops!",
                      subtitle: state.message,
                    );
                  } else if (state is WardrobeLoadedState) {
                    if (state.clothingItems.isEmpty) {
                      return _buildEmptyState(
                        icon: Icons.checkroom_outlined,
                        title: "Empty closet",
                        subtitle: "Start adding your clothes",
                      );
                    }

                    final categories = <String>[
                      'All',
                      'Favorites',
                      ...<String>{...state.clothingItems.map((e) => e.category)},
                    ];

                    final filtered = switch (_selectedFilter) {
                      'All' => state.clothingItems,
                      'Favorites' =>
                          state.clothingItems.where((e) => e.isFavorite).toList(),
                      _ => state.clothingItems
                          .where((e) => e.category == _selectedFilter)
                          .toList(),
                    };

                    return Column(
                      children: [
                        _buildFilterChips(categories),
                        Expanded(
                          child: filtered.isEmpty
                              ? _buildEmptyState(
                            icon: Icons.search_off_rounded,
                            title: "Nothing here",
                            subtitle:
                            "No items in \"$_selectedFilter\" yet",
                          )
                              : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              4,
                              20,
                              100,
                            ),
                            gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.7,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 18,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return GestureDetector(
                                onTap: () {
                                  final bloc = context.read<WardrobeBloc>();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BlocProvider.value(
                                        value: bloc,
                                        child: ClothingDetailPage(
                                          userId: widget.userId,
                                          item: item,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                child: _ClosetCard(
                                  imageUrl: item.imageUrl,
                                  name: item.name,
                                  category: item.category,
                                  isFavorite: item.isFavorite,
                                  onDelete: () => _showDeleteDialog(
                                    context,
                                    widget.userId,
                                    item.id,
                                  ),
                                  onToggleFavorite: () {
                                    context.read<WardrobeBloc>().add(
                                      WardrobeToggleFavoriteEvent(
                                        userId: widget.userId,
                                        itemId: item.id,
                                        isFavorite: !item.isFavorite,
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  }
                  return _buildEmptyState(
                    icon: Icons.checkroom_outlined,
                    title: "Your closet awaits",
                    subtitle: "Add your first clothing item",
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "Closet",
              style: Theme.of(context).textTheme.displayMedium,
            ),
          ),
          Builder(
            builder: (context) {
              return GestureDetector(
                onTap: () {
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
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add, size: 22, color: Colors.white),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(List<String> categories) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = category == _selectedFilter;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = category),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppTheme.inkColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected
                      ? AppTheme.inkColor
                      : AppTheme.mutedColor.withValues(alpha: 0.8),
                ),
              ),
              child: Text(
                category,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppTheme.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.mutedColor,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 48, color: AppTheme.secondaryColor),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, String userId, String itemId) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Remove Item?",
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          "This will permanently remove this item from your closet.",
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              "Cancel",
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<WardrobeBloc>().add(
                WardrobeDeleteClothingItemEvent(userId: userId, itemId: itemId),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.secondaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text("Remove", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _ClosetCard extends StatelessWidget {
  final String imageUrl;
  final String name;
  final String category;
  final bool isFavorite;
  final VoidCallback onDelete;
  final VoidCallback onToggleFavorite;

  const _ClosetCard({
    required this.imageUrl,
    required this.name,
    required this.category,
    required this.isFavorite,
    required this.onDelete,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.inkColor.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: AppTheme.mutedColor.withValues(alpha: 0.4),
                        child: const Center(
                          child: Icon(
                            Icons.image_outlined,
                            color: AppTheme.textLight,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: AppTheme.mutedColor.withValues(alpha: 0.4),
                        child: const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AppTheme.textLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: GestureDetector(
                    onTap: onToggleFavorite,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        size: 16,
                        color: isFavorite ? AppTheme.primaryColor : AppTheme.textLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.mutedColor.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    category,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}