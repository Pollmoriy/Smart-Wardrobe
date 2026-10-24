import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/presentation/widgets/community_ui.dart';
import 'package:mm/features/outfits/data/datasources/outfit_remote_data_source.dart';
import 'package:mm/features/outfits/data/models/outfit_model.dart';
import 'package:mm/features/outfits/presentation/pages/ai_outfit_page.dart'
    show kOutfitOccasions, kOutfitStyles;
import 'package:mm/features/outfits/presentation/widgets/outfit_arrange_canvas.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final _client = Supabase.instance.client;
  late final CommunityDataSource _source = CommunityDataSource(client: _client);
  late final OutfitRemoteDataSourceImpl _outfitSource =
  OutfitRemoteDataSourceImpl(supabaseClient: _client);
  String get _myId => _client.auth.currentUser!.id;

  final _captionController = TextEditingController();
  final _collageKey = GlobalKey();

  int _tab = 0; // 0 try-on, 1 outfit collage
  bool _loading = true;
  List<String> _tryOns = [];
  List<OutfitModel> _outfits = [];
  String? _selectedTryOn;
  OutfitModel? _selectedOutfit;
  String? _style;
  String? _occasion;
  bool _publishing = false;

  bool get _canPublish =>
      !_publishing && (_tab == 0 ? _selectedTryOn != null : _selectedOutfit != null);

  @override
  void initState() {
    super.initState();
    _captionController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadSources();
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _loadSources() async {
    try {
      final results = await Future.wait<dynamic>([
        _source.getMyTryOnImages(_myId),
        _outfitSource.getOutfits(_myId),
      ]);
      if (!mounted) return;
      setState(() {
        _tryOns = results[0] as List<String>;
        _outfits = results[1] as List<OutfitModel>;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _publish() async {
    setState(() => _publishing = true);
    try {
      late final String imageUrl;
      late final String source;

      if (_tab == 0) {
        imageUrl = _selectedTryOn!;
        source = 'tryon';
      } else {
        final boundary = _collageKey.currentContext!.findRenderObject()
        as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 4);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        imageUrl = await _source.uploadPostImage(
          _myId,
          data!.buffer.asUint8List(),
        );
        source = 'collage';
      }

      final caption = _captionController.text.trim();
      await _source.createPost(
        userId: _myId,
        imageUrl: imageUrl,
        caption: caption.isEmpty ? null : caption,
        style: _style,
        occasion: _occasion,
        source: source,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        showAuthError(context, 'Could not publish: $e');
        setState(() => _publishing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: OutfitPageHeader(
                  eyebrow: 'Share',
                  title: 'New post',
                  onBack: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(
                  child: CircularProgressIndicator(color: AuthColors.ink),
                )
                    : SingleChildScrollView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  child: AuthFadeIn(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GlassSegmented(
                          labels: const ['Try-On', 'Collage'],
                          icons: const [
                            Icons.camera_alt_rounded,
                            Icons.auto_awesome_rounded,
                          ],
                          index: _tab,
                          onChanged: (i) => setState(() => _tab = i),
                        ),
                        const SizedBox(height: 20),
                        OutfitSectionLabel(
                          _tab == 0 ? 'Pick a try-on' : 'Pick an outfit',
                        ),
                        _tab == 0 ? _tryOnPicker() : _outfitPicker(),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 280),
                          alignment: Alignment.topCenter,
                          child: _preview(),
                        ),
                        const SizedBox(height: 22),
                        GlassPanel(
                          radius: 30,
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const OutfitSectionLabel('Caption'),
                              TextField(
                                controller: _captionController,
                                maxLength: 300,
                                minLines: 2,
                                maxLines: 4,
                                cursorColor: AuthColors.ink,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AuthColors.ink,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Tell people about this look…',
                                  hintStyle: TextStyle(
                                    color: AuthColors.muted
                                        .withValues(alpha: 0.65),
                                  ),
                                  counterText: '',
                                  filled: true,
                                  fillColor:
                                  Colors.white.withValues(alpha: 0.7),
                                  contentPadding: const EdgeInsets.all(16),
                                  border: _border(Colors.white),
                                  enabledBorder: _border(
                                    Colors.white.withValues(alpha: 0.95),
                                  ),
                                  focusedBorder:
                                  _border(AuthColors.ink, 1.3),
                                ),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: 6,
                                    right: 4,
                                  ),
                                  child: Text(
                                    '${_captionController.text.length}/300',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AuthColors.muted,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const OutfitSectionLabel('Style'),
                              OutfitChipWrap(
                                options: kOutfitStyles,
                                selected: _style,
                                onSelected: (v) => setState(
                                      () => _style = _style == v ? null : v,
                                ),
                              ),
                              const SizedBox(height: 20),
                              const OutfitSectionLabel('Occasion'),
                              OutfitChipWrap(
                                options: kOutfitOccasions,
                                selected: _occasion,
                                onSelected: (v) => setState(
                                      () => _occasion =
                                  _occasion == v ? null : v,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 26),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 250),
                          opacity: (_canPublish || _publishing) ? 1 : 0.4,
                          child: IgnorePointer(
                            ignoring: !_canPublish,
                            child: AuthPrimaryButton(
                              label: 'Publish',
                              loading: _publishing,
                              onPressed: _publish,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: c, width: w),
  );

  Widget _selectableTile({
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
    double width = 96,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: width,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: Colors.white.withValues(alpha: 0.8),
          border: Border.all(
            color: selected ? AuthColors.ink : Colors.white,
            width: selected ? 2.5 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? AuthColors.violetGlow.withValues(alpha: 0.4)
                  : const Color(0x145B3FA0),
              blurRadius: selected ? 16 : 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(borderRadius: BorderRadius.circular(17), child: child),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                scale: selected ? 1 : 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AuthColors.ink,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyHint(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: outfitGlass(radius: 22),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 20, color: AuthColors.violetGlow),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13.5, height: 1.4, color: AuthColors.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tryOnPicker() {
    if (_tryOns.isEmpty) {
      return _emptyHint(
        'No try-ons yet. Open one of your outfits and generate a Try-On first.',
      );
    }
    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: _tryOns.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final url = _tryOns[index];
          return _selectableTile(
            selected: _selectedTryOn == url,
            onTap: () => setState(() => _selectedTryOn = url),
            child: CachedNetworkImage(imageUrl: url, fit: BoxFit.cover),
          );
        },
      ),
    );
  }

  Widget _outfitPicker() {
    if (_outfits.isEmpty) {
      return _emptyHint('No outfits yet. Build one in the Outfits tab first.');
    }
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: _outfits.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final outfit = _outfits[index];
          return _selectableTile(
            selected: _selectedOutfit?.id == outfit.id,
            width: 104,
            onTap: () => setState(() {
              _selectedOutfit = outfit;
              if (outfit.style != null && kOutfitStyles.contains(outfit.style)) {
                _style = outfit.style;
              }
              if (outfit.occasion != null &&
                  kOutfitOccasions.contains(outfit.occasion)) {
                _occasion = outfit.occasion;
              }
            }),
            child: Center(
              child: OutfitCollagePreview(items: outfit.items, radius: 17),
            ),
          );
        },
      ),
    );
  }

  Widget _preview() {
    if (_tab == 0) {
      if (_selectedTryOn == null) return const SizedBox(width: double.infinity);
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Center(
          child: Container(
            width: 250,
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: CachedNetworkImage(
                  imageUrl: _selectedTryOn!,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_selectedOutfit == null) return const SizedBox(width: double.infinity);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Center(
        child: Container(
          width: 260,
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            // The captured PNG is exactly what gets published.
            child: RepaintBoundary(
              key: _collageKey,
              child: ColoredBox(
                color: Colors.white,
                child: OutfitCollagePreview(
                  items: _selectedOutfit!.items,
                  radius: 0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}