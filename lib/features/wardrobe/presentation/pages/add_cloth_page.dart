import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/wardrobe/data/datasources/clothing_ai_service.dart';
import 'package:mm/features/wardrobe/presentation/bloc/wardrobe_bloc/wardrobe_bloc.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart';

class AddClothPage extends StatefulWidget {
  final String userId;
  const AddClothPage({super.key, required this.userId});

  @override
  State<AddClothPage> createState() => _AddClothPageState();
}

class _AddClothPageState extends State<AddClothPage> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _ai = ClothingAiService();

  File? _selectedImage;
  File? _cleanedImage; // garment on white, made by the phone
  String? _selectedCategory;
  String? _selectedColor;
  String? _selectedSeason;

  bool _analyzing = false;
  bool _aiFilled = false;
  bool _useCleaned = true;
  int _analysisToken = 0; // lets us ignore results for a replaced photo

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 88,
    );
    if (pickedFile != null) {
      final file = File(pickedFile.path);
      setState(() => _selectedImage = file);
      _runAnalysis(file);
    }
  }

  Future<void> _runAnalysis(File file) async {
    final token = ++_analysisToken;
    setState(() {
      _analyzing = true;
      _aiFilled = false;
      _cleanedImage = null;
      _useCleaned = true;
    });
    try {
      final result = await _ai.analyze(
        file,
        categories: [
          for (final group in kClothingCategoryGroups.values)
            for (final c in group) c['name'] as String,
        ],
        colors: [for (final c in kClothingColors) c['name'] as String],
        seasons: kClothingSeasons,
      );
      if (!mounted || token != _analysisToken) return;
      setState(() {
        _cleanedImage = result.cleanedImage;
        if (_nameController.text.trim().isEmpty && result.name != null) {
          _nameController.text = result.name!;
        }
        _selectedCategory ??= result.category;
        _selectedColor ??= result.color;
        _selectedSeason ??= result.season;
        _aiFilled = result.hasAttributes;
      });
      if (!result.hasAnything) {
        showAuthError(
          context,
          'AI could not analyze this photo. Please fill in the details.',
        );
      }
    } catch (e) {
      debugPrint('AddCloth: AI analysis failed - $e');
      if (mounted && token == _analysisToken) {
        showAuthError(
          context,
          'AI is unavailable right now. You can fill in the details manually.',
        );
      }
    } finally {
      if (mounted && token == _analysisToken) {
        setState(() => _analyzing = false);
      }
    }
  }

  void _showImageSourceSheet() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(12),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AuthColors.ink.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _SourceOption(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _pickImage(ImageSource.gallery);
                      },
                    ),
                    _SourceOption(
                      icon: Icons.camera_alt_outlined,
                      label: 'Camera',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _pickImage(ImageSource.camera);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_selectedImage == null) {
      showAuthError(context, 'Please add a photo of your piece');
      return;
    }
    if (_analyzing) {
      showAuthError(context, 'Please wait, AI is analyzing the photo…');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      showAuthError(context, 'Please pick a category');
      return;
    }
    final imageFile = (_useCleaned && _cleanedImage != null)
        ? _cleanedImage!
        : _selectedImage!;
    context.read<WardrobeBloc>().add(
      WardrobeAddClothingItemEvent(
        userId: widget.userId,
        name: _nameController.text.trim(),
        category: _selectedCategory!,
        imageFile: imageFile,
        color: _selectedColor,
        season: _selectedSeason,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: BlocListener<WardrobeBloc, WardrobeState>(
            listener: (context, state) {
              if (state is WardrobeErrorState) {
                showAuthError(context, state.message);
              } else if (state is WardrobeLoadedState) {
                Navigator.pop(context);
              }
            },
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Row(
                    children: [
                      AuthGlassIconButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'NEW PIECE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.8,
                              color: AuthColors.muted,
                            ),
                          ),
                          Text(
                            'Add clothing',
                            style: AuthText.headline.copyWith(fontSize: 30),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildPhotoCard(),
                          _buildAiControls(),
                          if (_selectedImage == null) ...[
                            const SizedBox(height: 14),
                            const Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _TipChip('Plain background'),
                                _TipChip('Lay flat or hang'),
                                _TipChip('Good light'),
                              ],
                            ),
                          ],
                          const SizedBox(height: 26),
                          AuthField(
                            label: 'Item name',
                            hint: 'e.g. Blue denim jacket',
                            controller: _nameController,
                            textInputAction: TextInputAction.done,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Please enter a name'
                                : null,
                          ),
                          const SizedBox(height: 26),
                          _Section(
                            title: 'Category',
                            value: _selectedCategory,
                          ),
                          CategoryPicker(
                            selectedCategory: _selectedCategory,
                            onSelected: (name) =>
                                setState(() => _selectedCategory = name),
                          ),
                          const SizedBox(height: 22),
                          _Section(title: 'Color', value: _selectedColor),
                          ColorPicker(
                            selectedColor: _selectedColor,
                            onSelected: (name) =>
                                setState(() => _selectedColor = name),
                          ),
                          const SizedBox(height: 18),
                          _Section(title: 'Season', value: _selectedSeason),
                          SeasonPicker(
                            selectedSeason: _selectedSeason,
                            onSelected: (s) =>
                                setState(() => _selectedSeason = s),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: BlocBuilder<WardrobeBloc, WardrobeState>(
                    builder: (context, state) => AuthPrimaryButton(
                      label: 'Add to closet',
                      loading: state is WardrobeLoadingState,
                      onPressed: _submit,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "AI cutout / Original" switch, the "filled by AI" hint and the retry link.
  Widget _buildAiControls() {
    final children = <Widget>[];

    if (_cleanedImage != null) {
      children.addAll([
        const SizedBox(height: 12),
        Row(
          children: [
            GlassChoiceChip(
              label: 'AI cutout',
              icon: Icons.auto_awesome_rounded,
              selected: _useCleaned,
              onTap: () => setState(() => _useCleaned = true),
            ),
            const SizedBox(width: 8),
            GlassChoiceChip(
              label: 'Original',
              selected: !_useCleaned,
              onTap: () => setState(() => _useCleaned = false),
            ),
          ],
        ),
      ]);
    }

    if (_aiFilled && !_analyzing) {
      children.addAll([
        const SizedBox(height: 12),
        const Row(
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              size: 14,
              color: AuthColors.violetGlow,
            ),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Details filled in by AI. Check them and edit if needed.',
                style: TextStyle(fontSize: 12, color: AuthColors.muted),
              ),
            ),
          ],
        ),
      ]);
    }

    if (_selectedImage != null &&
        !_analyzing &&
        !_aiFilled &&
        _cleanedImage == null) {
      children.addAll([
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => _runAnalysis(_selectedImage!),
          child: const Text(
            'Analyze with AI',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AuthColors.ink,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildPhotoCard() {
    final showCleaned = _useCleaned && _cleanedImage != null;
    final photo = showCleaned ? _cleanedImage : _selectedImage;
    return GestureDetector(
      onTap: _showImageSourceSheet,
      child: Container(
        width: double.infinity,
        height: 300,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Color(0x225B3FA0),
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: photo != null
            ? ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: Colors.white,
                child: Image.file(
                  photo,
                  fit: showCleaned ? BoxFit.contain : BoxFit.cover,
                ),
              ),
              if (_analyzing)
                Positioned.fill(
                  child: Container(
                    color: Colors.white.withValues(alpha: 0.6),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: AuthColors.ink,
                          strokeWidth: 2.5,
                        ),
                        SizedBox(height: 14),
                        Text(
                          'AI is analyzing your piece…',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AuthColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                top: 12,
                right: 12,
                child: GestureDetector(
                  onTap: () => setState(() {
                    _selectedImage = null;
                    _cleanedImage = null;
                    _analyzing = false;
                    _aiFilled = false;
                    _analysisToken++;
                  }),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: AuthColors.ink,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 14,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.refresh_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Change',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        )
            : GlassPanel(
          radius: 30,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Center(
                  child: Icon(
                    Icons.checkroom_rounded,
                    size: 190,
                    color: AuthColors.ink.withValues(alpha: 0.06),
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Pulse(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AuthColors.violetGlow
                                .withValues(alpha: 0.45),
                            blurRadius: 22,
                            offset: const Offset(-4, 10),
                          ),
                          BoxShadow(
                            color: AuthColors.pinkGlow
                                .withValues(alpha: 0.4),
                            blurRadius: 22,
                            offset: const Offset(4, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add_a_photo_outlined,
                        size: 30,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Tap to add photo',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AuthColors.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String? value;

  const _Section({required this.title, this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.3,
              color: AuthColors.muted,
            ),
          ),
          const Spacer(),
          if (value != null)
            Text(
              value!,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AuthColors.ink,
              ),
            ),
        ],
      ),
    );
  }
}

class _TipChip extends StatelessWidget {
  final String text;
  const _TipChip(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, size: 13, color: AuthColors.ink),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AuthColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SourceOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: Colors.white.withValues(alpha: 0.72),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x145B3FA0),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Icon(icon, size: 30, color: AuthColors.ink),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AuthColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gentle looping scale pulse for the camera button.
class _Pulse extends StatefulWidget {
  final Widget child;
  const _Pulse({required this.child});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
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
      builder: (context, child) => Transform.scale(
        scale: 0.94 + 0.12 * Curves.easeInOut.transform(_c.value),
        child: child,
      ),
      child: widget.child,
    );
  }
}