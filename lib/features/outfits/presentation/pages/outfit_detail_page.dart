import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/outfits/data/datasources/outfit_detail_data_source.dart';
import 'package:mm/features/outfits/data/models/outfit_model.dart';
import 'package:mm/features/outfits/presentation/bloc/outfit_bloc.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_arrange_canvas.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

class OutfitDetailPage extends StatefulWidget {
  final String userId;
  final OutfitModel outfit;
  final List<OutfitModel> allOutfits;

  const OutfitDetailPage({
    super.key,
    required this.userId,
    required this.outfit,
    this.allOutfits = const [],
  });

  @override
  State<OutfitDetailPage> createState() => _OutfitDetailPageState();
}

class _OutfitDetailPageState extends State<OutfitDetailPage> {
  final _dataSource = OutfitDetailDataSourceImpl(
    supabaseClient: Supabase.instance.client,
  );
  final _pageController = PageController();

  bool _loadingCache = true;
  String? _cachedTryOnUrl;
  String? _generationError;
  bool _isGenerating = false;
  int _wornCount = 0;
  bool _markingWorn = false;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    try {
      final results = await Future.wait([
        _dataSource.getCachedTryOnUrl(widget.outfit.id),
        _dataSource.getWornCount(widget.outfit.id),
      ]);
      if (!mounted) return;
      setState(() {
        _cachedTryOnUrl = results[0] as String?;
        _wornCount = results[1] as int;
        _loadingCache = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingCache = false);
    }
  }

  Future<void> _generate(OutfitModel current) async {
    setState(() {
      _isGenerating = true;
      _generationError = null;
    });
    try {
      final url = await _dataSource.generateAndSaveTryOn(
        userId: widget.userId,
        outfitId: current.id,
        garmentUrls: current.items.map((i) => i.item.imageUrl).toList(),
      );
      if (!mounted) return;
      setState(() {
        _cachedTryOnUrl = url;
        _isGenerating = false;
      });
      _pageController.animateToPage(
        1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _generationError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _markWorn() async {
    setState(() => _markingWorn = true);
    try {
      final count = await _dataSource.markWorn(widget.outfit.id);
      if (mounted) setState(() => _wornCount = count);
    } catch (_) {
      // Non-critical: fail quietly.
    } finally {
      if (mounted) setState(() => _markingWorn = false);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OutfitBloc, OutfitState>(
      listener: (context, state) {
        if (state is OutfitLoadedState) {
          final stillExists = state.outfits.any((o) => o.id == widget.outfit.id);
          if (!stillExists && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.pop(context);
          }
        }
      },
      builder: (context, state) {
        OutfitModel current = widget.outfit;
        if (state is OutfitLoadedState) {
          final match = state.outfits.where((o) => o.id == widget.outfit.id);
          if (match.isNotEmpty) current = match.first;
        }

        final similar = widget.allOutfits
            .where(
              (o) =>
          o.id != current.id &&
              ((current.occasion != null && o.occasion == current.occasion) ||
                  (current.style != null && o.style == current.style)),
        )
            .take(6)
            .toList();

        return AuthBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                child: AuthFadeIn(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AuthGlassIconButton(
                            icon: Icons.arrow_back_rounded,
                            onTap: () => Navigator.pop(context),
                          ),
                          const Spacer(),
                          OutfitHeartButton(
                            size: 46,
                            isFavorite: current.isFavorite,
                            onTap: () {
                              context.read<OutfitBloc>().add(
                                OutfitToggleFavoriteEvent(
                                  userId: widget.userId,
                                  outfitId: current.id,
                                  isFavorite: !current.isFavorite,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 2-slide carousel: collage, then the try-on on you
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x225B3FA0),
                              blurRadius: 30,
                              offset: Offset(0, 14),
                            ),
                          ],
                        ),
                        child: AspectRatio(
                          aspectRatio: kOutfitCanvasWidth / kOutfitCanvasHeight,
                          child: PageView(
                            controller: _pageController,
                            onPageChanged: (i) => setState(() => _currentPage = i),
                            children: [
                              OutfitCollagePreview(items: current.items, radius: 28),
                              _buildTryOnSlide(current),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 2; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: i == _currentPage ? 22 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i == _currentPage
                                      ? AuthColors.ink
                                      : AuthColors.ink.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: Text(
                          _currentPage == 0 ? 'The look' : 'On you',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                            color: AuthColors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (current.occasion != null)
                        Text(
                          current.occasion!,
                          style: AuthText.headline.copyWith(fontSize: 34),
                        ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (current.style != null) _tag(current.style!),
                          if (current.season != null) _tag(current.season!),
                          _tag(
                            '${current.items.length} ${current.items.length == 1 ? 'piece' : 'pieces'}',
                          ),
                        ],
                      ),

                      if (current.aiExplanation != null &&
                          current.aiExplanation!.isNotEmpty) ...[
                        const SizedBox(height: 18),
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
                                  current.aiExplanation!,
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
                      ],

                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                        decoration: outfitGlass(radius: 24),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: AuthColors.ink,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.checkroom_rounded,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _wornCount == 0
                                    ? 'Never worn yet'
                                    : 'Worn $_wornCount time${_wornCount == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AuthColors.ink,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _markingWorn ? null : _markWorn,
                              child: _markingWorn
                                  ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AuthColors.ink,
                                ),
                              )
                                  : const Text(
                                'Mark as worn',
                                style: TextStyle(
                                  color: AuthColors.ink,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),
                      OutfitGlassButton(
                        label: 'Delete outfit',
                        icon: Icons.delete_outline_rounded,
                        color: AuthColors.error,
                        onTap: () => _confirmDelete(context, current.id),
                      ),

                      if (similar.isNotEmpty) ...[
                        const SizedBox(height: 30),
                        const Text(
                          'Similar outfits',
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: AuthColors.ink,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 190,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            itemCount: similar.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final o = similar[index];
                              return OutfitPressable(
                                onTap: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BlocProvider.value(
                                        value: context.read<OutfitBloc>(),
                                        child: OutfitDetailPage(
                                          userId: widget.userId,
                                          outfit: o,
                                          allOutfits: widget.allOutfits,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 136,
                                  padding: const EdgeInsets.all(5),
                                  decoration: outfitGlass(radius: 24),
                                  child: Center(
                                    child: OutfitCollagePreview(
                                      items: o.items,
                                      radius: 19,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _slideShell({required Widget child}) {
    return GlassPanel(
      radius: 28,
      padding: const EdgeInsets.all(24),
      child: Center(child: child),
    );
  }

  Widget _buildTryOnSlide(OutfitModel current) {
    if (_loadingCache) {
      return _slideShell(
        child: const CircularProgressIndicator(color: AuthColors.ink),
      );
    }

    if (_isGenerating) {
      return _slideShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const OutfitPulseOrb(size: 84),
            const Text(
              'Dressing you up…',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AuthColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text('This can take a moment', style: AuthText.subtitle),
          ],
        ),
      );
    }

    if (_cachedTryOnUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: CachedNetworkImage(
          imageUrl: _cachedTryOnUrl!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    }

    return _slideShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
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
            child: const Icon(
              Icons.person_outline_rounded,
              size: 34,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'See this outfit on you',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'serif',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AuthColors.ink,
            ),
          ),
          if (_generationError != null) ...[
            const SizedBox(height: 10),
            Text(
              _generationError!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AuthColors.error),
            ),
          ],
          const SizedBox(height: 20),
          AuthPrimaryButton(
            label: 'Generate try-on',
            loading: false,
            onPressed: () => _generate(current),
          ),
        ],
      ),
    );
  }

  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: outfitGlass(radius: 18),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AuthColors.ink,
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String outfitId) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Delete outfit?',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
        content: const Text(
          'This will permanently remove this outfit.',
          style: TextStyle(color: AuthColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(color: AuthColors.muted)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<OutfitBloc>().add(
                OutfitDeleteEvent(userId: widget.userId, outfitId: outfitId),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AuthColors.ink,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}