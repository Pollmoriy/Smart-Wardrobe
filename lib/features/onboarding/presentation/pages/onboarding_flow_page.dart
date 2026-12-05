import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:flutter/services.dart';

const kStyleOptions = [
  {'name': 'Minimalist', 'asset': 'lib/core/assets/style_minimalist.jpg'},
  {'name': 'Streetwear', 'asset': 'lib/core/assets/style_streetwear.jpg'},
  {'name': 'Romantic', 'asset': 'lib/core/assets/style_romantic.jpg'},
  {'name': 'Casual', 'asset': 'lib/core/assets/style_casual.jpg'},
  {'name': 'Boho', 'asset': 'lib/core/assets/style_boho.jpg'},
  {'name': 'Glam', 'asset': 'lib/core/assets/style_glam.jpg'},
  {'name': 'Y2K', 'asset': 'lib/core/assets/style_y2k.jpg'},
  {'name': 'Vintage', 'asset': 'lib/core/assets/style_vintage.jpg'},
  {'name': 'Old Money', 'asset': 'lib/core/assets/style_old_money.jpg'},
  {'name': 'Sport', 'asset': 'lib/core/assets/style_sport.jpg'},
];

const kGenderOptions = ['Woman', 'Man', 'Non-binary', 'Prefer not to say'];

const _kTotalSteps = 8;

const _kMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

final _usernameRegex = RegExp(r'^[a-z0-9._]{3,30}$');

bool _isAtLeast13(DateTime d) {
  final now = DateTime.now();
  var age = now.year - d.year;
  if (now.month < d.month || (now.month == d.month && now.day < d.day)) {
    age--;
  }
  return age >= 13;
}

class OnboardingFlowPage extends StatefulWidget {
  const OnboardingFlowPage({super.key});

  @override
  State<OnboardingFlowPage> createState() => _OnboardingFlowPageState();
}

class _OnboardingFlowPageState extends State<OnboardingFlowPage> {
  final _client = Supabase.instance.client;
  String get _userId => _client.auth.currentUser!.id;

  PageController _controller = PageController();  int _step = 0;
  static const _totalSteps = _kTotalSteps;

  String? _gender;
  final _usernameController = TextEditingController();
  String? _usernameError;
  DateTime? _dateOfBirth;
  final Set<String> _selectedStyles = {};
  File? _facePhoto;
  File? _bodyPhoto;
  bool _isBusy = false;
  String? _faceUrl; // already uploaded (resume support)
  String? _bodyUrl;
  bool _notificationsOn = false;
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    _restoreProgress();
  }

  @override
  void dispose() {
    _controller.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  /// Loads whatever was already saved, so closing the app mid-way loses nothing.
  Future<void> _restoreProgress() async {
    try {
      final row = await _client
          .from('users')
          .select(
        'gender, username, date_of_birth, style_preferences, '
            'face_photo_url, body_photo_url',
      )
          .eq('id', _userId)
          .maybeSingle();
      if (row != null) {
        final dob = row['date_of_birth'] as String?;
        _gender = row['gender'] as String?;
        _usernameController.text = (row['username'] as String?) ?? '';
        _dateOfBirth = dob != null ? DateTime.tryParse(dob) : null;
        _selectedStyles
          ..clear()
          ..addAll(
            ((row['style_preferences'] as List?) ?? const []).cast<String>(),
          );
        _faceUrl = row['face_photo_url'] as String?;
        _bodyUrl = row['body_photo_url'] as String?;
      }
    } catch (e) {
      debugPrint('Onboarding: restore failed - $e');
    }
    if (!mounted) return;

    final start = _firstIncompleteStep();
    _controller.dispose();
    _controller = PageController(initialPage: start);
    setState(() {
      _step = start;
      _restoring = false;
    });
  }

  int _firstIncompleteStep() {
    if (_gender == null) return 0;
    if (!_usernameRegex.hasMatch(_usernameController.text.trim())) return 1;
    if (_dateOfBirth == null || !_isAtLeast13(_dateOfBirth!)) return 2;
    if (_selectedStyles.isEmpty) return 3;
    if (_faceUrl == null) return 4;
    return 5;
  }

  Future<void> _saveFields(Map<String, dynamic> data) async {
    await _client.from('users').update(data).eq('id', _userId);
  }

  Future<String?> _uploadPhoto(File? file, String folder) async {
    if (file == null) return null;
    final path = '$folder/$_userId.jpg';
    await _client.storage
        .from('avatars')
        .upload(path, file, fileOptions: const FileOptions(upsert: true));
    // ?v= makes sure a re-uploaded photo is not served from a stale cache.
    return '${_client.storage.from('avatars').getPublicUrl(path)}'
        '?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    _controller.animateToPage(
      step,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  bool get _canContinue {
    switch (_step) {
      case 0:
        return _gender != null;
      case 1:
        return _usernameRegex.hasMatch(_usernameController.text.trim());
      case 2:
        return _dateOfBirth != null && _isAtLeast13(_dateOfBirth!);
      case 3:
        return _selectedStyles.isNotEmpty;
      case 4:
        return _facePhoto != null || _faceUrl != null;
      default:
        return true; // body photo, notifications, location are all skippable
    }
  }

  bool get _canSkip => _step >= 5;

  String get _buttonLabel {
    switch (_step) {
      case 6:
        return 'Allow notifications';
      case 7:
        return 'Allow & finish';
      default:
        return 'Continue';
    }
  }

  String get _skipLabel {
    switch (_step) {
      case 5:
        return 'Skip for now';
      case 6:
        return 'Not now';
      default:
        return 'Skip & finish';
    }
  }

  Future<void> _pickImage({
    required ImageSource source,
    required ValueChanged<File> onPicked,
  }) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1000,
      maxHeight: 1400,
      imageQuality: 88,
    );
    if (picked != null) onPicked(File(picked.path));
  }

  void _showImageSourceSheet(ValueChanged<File> onPicked) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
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
                    _sourceOption(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onTap: () {
                        Navigator.pop(context);
                        _pickImage(
                          source: ImageSource.gallery,
                          onPicked: onPicked,
                        );
                      },
                    ),
                    _sourceOption(
                      icon: Icons.camera_alt_outlined,
                      label: 'Camera',
                      onTap: () {
                        Navigator.pop(context);
                        _pickImage(
                          source: ImageSource.camera,
                          onPicked: onPicked,
                        );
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

  Widget _sourceOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: _glassTileDecoration(selected: false, radius: 24),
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

  Future<bool> _isUsernameAvailable(String username) async {
    final client = Supabase.instance.client;
    final myId = client.auth.currentUser?.id;
    final existing = await client
        .from('users')
        .select('id')
        .eq('username', username)
        .maybeSingle();
    if (existing == null) return true;
    return existing['id'] == myId;
  }

  Future<void> _submitOnboarding() async {
    setState(() => _isBusy = true);
    try {
      final client = Supabase.instance.client;
      final userId = client.auth.currentUser!.id;

      String? faceUrl;
      if (_facePhoto != null) {
        final path = 'faces/$userId.jpg';
        await client.storage.from('avatars').upload(
          path,
          _facePhoto!,
          fileOptions: const FileOptions(upsert: true),
        );
        faceUrl = client.storage.from('avatars').getPublicUrl(path);
      }

      String? bodyUrl;
      if (_bodyPhoto != null) {
        final path = 'bodies/$userId.jpg';
        await client.storage.from('avatars').upload(
          path,
          _bodyPhoto!,
          fileOptions: const FileOptions(upsert: true),
        );
        bodyUrl = client.storage.from('avatars').getPublicUrl(path);
      }

      await client.from('users').update({
        'gender': _gender,
        'username': _usernameController.text.trim(),
        'date_of_birth': _dateOfBirth!.toIso8601String().split('T').first,
        'style_preferences': _selectedStyles.toList(),
        if (faceUrl != null) 'face_photo_url': faceUrl,
        if (bodyUrl != null) 'body_photo_url': bodyUrl,
        'onboarding_completed': true,
      }).eq('id', userId);

      if (mounted) {
        context.read<AuthBloc>().add(AuthCheckRequested());
      }
    } catch (e) {
      if (mounted) showAuthError(context, 'Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _onContinuePressed() async {
    if (_step == 1) {
      setState(() {
        _isBusy = true;
        _usernameError = null;
      });
      final available = await _isUsernameAvailable(
        _usernameController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _isBusy = false);
      if (!available) {
        setState(() => _usernameError = 'That username is already taken');
        return;
      }
    }

    if (_step == 6) {
      await Permission.notification.request();
    }
    if (_step == 7) {
      await Permission.locationWhenInUse.request();
    }

    if (_step < _totalSteps - 1) {
      _goTo(_step + 1);
    } else {
      _submitOnboarding();
    }
  }

  void _skip() {
    if (_step < _totalSteps - 1) {
      _goTo(_step + 1);
    } else {
      _submitOnboarding();
    }
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            height: 46,
            child: _step > 0
                ? AuthGlassIconButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => _goTo(_step - 1),
            )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Row(
              children: List.generate(_totalSteps, (i) {
                final active = i <= _step;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    height: 4,
                    decoration: BoxDecoration(
                      color: active
                          ? AuthColors.ink
                          : AuthColors.ink.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              }),
            ),
          ),
          SizedBox(
            width: 60,
            child: _step == 0
                ? Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    context.read<AuthBloc>().add(AuthLogoutRequested()),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Log out',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AuthColors.muted,
                    ),
                  ),
                ),
              ),
            )
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildBottom() {
    final enabled = _canContinue && !_isBusy;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: _canContinue ? 1 : 0.4,
            child: IgnorePointer(
              ignoring: !enabled,
              child: AuthPrimaryButton(
                label: _buttonLabel,
                loading: _isBusy,
                onPressed: _onContinuePressed,
              ),
            ),
          ),
          if (_canSkip)
            TextButton(
              onPressed: _isBusy ? null : _skip,
              style: TextButton.styleFrom(
                foregroundColor: AuthColors.muted,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                _skipLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                ),
              ),
            )
          else
            const SizedBox(height: 12),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const Scaffold(
        backgroundColor: AuthColors.base,
        body: AuthBackdrop(
          child: Center(
            child: CircularProgressIndicator(color: AuthColors.ink),
          ),
        ),
      );
    }
    return PopScope(
        canPop: _step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _goTo(_step - 1);
        },
        child: Scaffold(
          backgroundColor: AuthColors.base,
          body: AuthBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: PageView(
                  controller: _controller,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    AuthFadeIn(
                      child: _GenderStep(
                        selected: _gender,
                        onSelected: (g) => setState(() => _gender = g),
                      ),
                    ),
                    AuthFadeIn(
                      child: _UsernameStep(
                        controller: _usernameController,
                        error: _usernameError,
                        onChanged: (_) {
                          if (_usernameError != null) {
                            setState(() => _usernameError = null);
                          } else {
                            setState(() {});
                          }
                        },
                      ),
                    ),
                    AuthFadeIn(
                      child: _BirthdateStep(
                        value: _dateOfBirth,
                        onChanged: (d) => setState(() => _dateOfBirth = d),
                      ),
                    ),
                    AuthFadeIn(
                      child: _StyleStep(
                        selected: _selectedStyles,
                        onToggle: (style) => setState(() {
                          _selectedStyles.contains(style)
                              ? _selectedStyles.remove(style)
                              : _selectedStyles.add(style);
                        }),
                      ),
                    ),
                    AuthFadeIn(
                      child: _PhotoStep(
                        step: 4,
                        title: 'Face pic',
                        subtitle:
                        'Add a clear photo of your face. It helps us build your avatar for virtual try-on.',
                        guideIcon: Icons.face_retouching_natural_rounded,
                        tips: const [
                          'Good light',
                          'Face the camera',
                          'No filters',
                        ],
                        photo: _facePhoto,
                        onTap: () => _showImageSourceSheet(
                              (f) => setState(() => _facePhoto = f),
                        ),
                        skippable: false,
                        photoUrl: _faceUrl,
                      ),
                    ),
                    AuthFadeIn(
                      child: _PhotoStep(
                        step: 5,
                        title: 'Body pic',
                        subtitle:
                        'Snap a full body photo, head to toe, with nobody else in the frame.',
                        guideIcon: Icons.accessibility_new_rounded,
                        tips: const [
                          'Full length',
                          'Fitted clothes',
                          'Plain background',
                        ],
                        photo: _bodyPhoto,
                        onTap: () => _showImageSourceSheet(
                              (f) => setState(() => _bodyPhoto = f),
                        ),
                        skippable: true,
                        photoUrl: _bodyUrl,
                      ),
                    ),
                    const AuthFadeIn(
                      child: _PermissionStep(
                        step: 6,
                        icon: Icons.notifications_active_rounded,
                        title: 'Get notified about daily outfit tips',
                        subtitle:
                        'We\'ll send gentle reminders and styling suggestions. You can turn this off anytime.',
                        mockIcon: Icons.auto_awesome_rounded,
                        mockTitle: 'Smart Wardrobe',
                        mockSubtitle: 'Try a boho look today ✨',
                      ),
                    ),
                    const AuthFadeIn(
                      child: _PermissionStep(
                        step: 7,
                        icon: Icons.location_on_rounded,
                        title: 'Dress for the weather near you',
                        subtitle:
                        'We use your location to suggest outfits that match the weather. Skip if you\'d rather not share it.',
                        mockIcon: Icons.wb_sunny_rounded,
                        mockTitle: 'Today near you',
                        mockSubtitle: '22°C · Sunny, light layers work best',
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottom(),
            ],
          ),
        ),
      ),)
    );
  }
}

// ───────────────────────── shared helpers ─────────────────────────

/// Non-blurred "glass" tile look (cheap to render, used for lists/choices).
BoxDecoration _glassTileDecoration({
  required bool selected,
  double radius = 20,
}) {
  if (selected) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
      ),
      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      boxShadow: [
        BoxShadow(
          color: AuthColors.violetGlow.withValues(alpha: 0.4),
          blurRadius: 22,
          offset: const Offset(-6, 10),
        ),
        BoxShadow(
          color: AuthColors.pinkGlow.withValues(alpha: 0.35),
          blurRadius: 22,
          offset: const Offset(6, 10),
        ),
      ],
    );
  }
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: Colors.white.withValues(alpha: 0.72),
    border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
    boxShadow: const [
      BoxShadow(
        color: Color(0x145B3FA0),
        blurRadius: 20,
        offset: Offset(0, 8),
      ),
    ],
  );
}

InputDecoration _glassInputDecoration({
  String? hint,
  String? errorText,
  String? prefixText,
  Widget? suffixIcon,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: AuthColors.muted.withValues(alpha: 0.65)),
    errorText: errorText,
    errorStyle: const TextStyle(color: AuthColors.error, fontSize: 12),
    prefixText: prefixText,
    prefixStyle: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AuthColors.muted,
    ),
    suffixIcon: suffixIcon,
    counterText: '',
    filled: true,
    fillColor: Colors.white.withValues(alpha: 0.7),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
    border: border(Colors.white),
    enabledBorder: border(Colors.white.withValues(alpha: 0.95)),
    focusedBorder: border(AuthColors.ink, 1.3),
    errorBorder: border(AuthColors.error),
    focusedErrorBorder: border(AuthColors.error, 1.3),
  );
}

class _StepScroll extends StatelessWidget {
  final List<Widget> children;
  const _StepScroll({required this.children});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final int step;
  final String title;
  final String? subtitle;

  const _StepHeader({required this.step, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 26),
        Text(
          'STEP ${step + 1} / $_kTotalSteps',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.6,
            color: AuthColors.muted,
          ),
        ),
        const SizedBox(height: 10),
        Text(title, style: AuthText.headline.copyWith(fontSize: 32)),
        if (subtitle != null) ...[
          const SizedBox(height: 10),
          Text(subtitle!, style: AuthText.subtitle),
        ],
        const SizedBox(height: 26),
      ],
    );
  }
}

/// Gentle looping scale/opacity pulse for decorative elements.
class _Pulse extends StatefulWidget {
  final Widget child;
  final double minScale;
  final double maxScale;
  final double minOpacity;
  final Duration duration;

  const _Pulse({
    required this.child,
    this.minScale = 0.94,
    this.maxScale = 1.06,
    this.minOpacity = 1,
    this.duration = const Duration(milliseconds: 1700),
  });

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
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
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Opacity(
          opacity: widget.minOpacity + (1 - widget.minOpacity) * t,
          child: Transform.scale(
            scale: widget.minScale + (widget.maxScale - widget.minScale) * t,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

// ───────────────────────── steps ─────────────────────────

class _GenderStep extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelected;

  const _GenderStep({required this.selected, required this.onSelected});

  IconData _iconFor(String option) {
    switch (option) {
      case 'Woman':
        return Icons.female_rounded;
      case 'Man':
        return Icons.male_rounded;
      case 'Non-binary':
        return Icons.transgender_rounded;
      default:
        return Icons.lock_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      children: [
        const _StepHeader(
          step: 0,
          title: 'What\'s your gender?',
          subtitle: 'We ask this to personalize your styling experience.',
        ),
        ...kGenderOptions.map((option) {
          final isSelected = selected == option;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => onSelected(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: _glassTileDecoration(selected: isSelected),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.15)
                            : AuthColors.ink.withValues(alpha: 0.06),
                      ),
                      child: Icon(
                        _iconFor(option),
                        size: 22,
                        color: isSelected ? Colors.white : AuthColors.ink,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        option,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : AuthColors.ink,
                        ),
                      ),
                    ),
                    AnimatedScale(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      scale: isSelected ? 1 : 0,
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _UsernameStep extends StatelessWidget {
  final TextEditingController controller;
  final String? error;
  final ValueChanged<String> onChanged;

  const _UsernameStep({
    required this.controller,
    required this.error,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final text = controller.text.trim();
    final tooShort = text.isNotEmpty && text.length < 3;
    final valid =
        error == null && _usernameRegex.hasMatch(controller.text.trim());
    return _StepScroll(
      children: [
        const _StepHeader(
          step: 1,
          title: 'Create a username',
          subtitle: 'You can change this anytime.',
        ),
        TextField(
          controller: controller,
          onChanged: onChanged,
          maxLength: 30,
          autocorrect: false,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._]')),
            TextInputFormatter.withFunction(
                  (oldValue, newValue) =>
                  newValue.copyWith(text: newValue.text.toLowerCase()),
            ),
          ],
          cursorColor: AuthColors.ink,
          style: const TextStyle(fontSize: 16, color: AuthColors.ink),
          decoration: _glassInputDecoration(
            hint: 'username',
            errorText: error ?? (tooShort ? 'At least 3 characters' : null),
            prefixText: '@ ',
            suffixIcon: valid
                ? const Icon(
              Icons.check_circle_rounded,
              color: AuthColors.ink,
              size: 22,
            )
                : null,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Lowercase letters (a-z), numbers, dots and underscores.',
                style: TextStyle(fontSize: 12, color: AuthColors.muted),
              ),
            ),
            Text(
              '${controller.text.length}/30',
              style: const TextStyle(fontSize: 12, color: AuthColors.muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _BirthdateStep extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  const _BirthdateStep({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final tooYoung = value != null && !_isAtLeast13(value!);
    return _StepScroll(
      children: [
        const _StepHeader(
          step: 2,
          title: 'Add your date of birth',
          subtitle:
          'This won\'t be part of your profile. We just need to make sure you\'re at least 13 years old.',
        ),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate:
              value ?? DateTime.now().subtract(const Duration(days: 6570)),
              firstDate: DateTime(1940),
              lastDate: DateTime.now(),
              builder: (context, child) => Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: AuthColors.ink,
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: AuthColors.ink,
                  ),
                ),
                child: child!,
              ),
            );
            if (picked != null) onChanged(picked);
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: _glassTileDecoration(selected: false),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AuthColors.ink,
                  ),
                  child: const Icon(
                    Icons.cake_outlined,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    value == null
                        ? 'Select a date'
                        : '${value!.day} ${_kMonths[value!.month - 1]} ${value!.year}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight:
                      value == null ? FontWeight.w400 : FontWeight.w600,
                      color: value == null
                          ? AuthColors.muted.withValues(alpha: 0.8)
                          : AuthColors.ink,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AuthColors.muted,
                ),
              ],
            ),
          ),
        ),
        if (tooYoung) ...[
          const SizedBox(height: 12),
          const Text(
            'You must be at least 13 years old to use Smart Wardrobe.',
            style: TextStyle(fontSize: 12, color: AuthColors.error),
          ),
        ],
      ],
    );
  }
}

class _StyleStep extends StatelessWidget {
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  const _StyleStep({required this.selected, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      children: [
        const _StepHeader(
          step: 3,
          title: 'Which styles do you like?',
          subtitle: 'Pick as many as you like.',
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.82,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: kStyleOptions.length,
          itemBuilder: (context, index) {
            final style = kStyleOptions[index];
            final name = style['name'] as String;
            final asset = style['asset'] as String;
            final isSelected = selected.contains(name);
            return GestureDetector(
              onTap: () => onToggle(name),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected ? Colors.white : Colors.transparent,
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isSelected
                          ? AuthColors.violetGlow.withValues(alpha: 0.45)
                          : const Color(0x155B3FA0),
                      blurRadius: isSelected ? 24 : 14,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        asset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AuthColors.lilac, AuthColors.pink],
                            ),
                          ),
                          child: const Icon(
                            Icons.checkroom_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                      // bottom gradient for the label
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 90,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0),
                                Colors.black.withValues(alpha: 0.65),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 14,
                        bottom: 12,
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontFamily: 'serif',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: AnimatedScale(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          scale: isSelected ? 1 : 0,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: const BoxDecoration(
                              color: AuthColors.ink,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            selected.isEmpty
                ? 'Select at least one style'
                : '${selected.length} selected',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AuthColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoStep extends StatelessWidget {
  final int step;
  final String title;
  final String subtitle;
  final IconData guideIcon;
  final List<String> tips;
  final File? photo;
  final VoidCallback onTap;
  final bool skippable;
  final String? photoUrl;

  const _PhotoStep({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.guideIcon,
    required this.tips,
    required this.photo,
    required this.onTap,
    required this.skippable,
    this.photoUrl,
  });

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      children: [
        _StepHeader(step: step, title: title, subtitle: subtitle),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            height: 320,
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
            child: (photo != null || photoUrl != null)
                ? ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  photo != null
                      ? Image.file(photo!, fit: BoxFit.cover)
                      : Image.network(photoUrl!, fit: BoxFit.cover),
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
                        guideIcon,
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
                              colors: [
                                Color(0xFF34343D),
                                Color(0xFF0B0B0E),
                              ],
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
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: tips
              .map(
                (t) => Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.95),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: AuthColors.ink,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    t,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AuthColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          )
              .toList(),
        ),
        const SizedBox(height: 14),
        const Text(
          'Your photos are stored securely and used only to create your avatar '
              'and try-on images. Images are generated with Google\'s Gemini API.',
          style: TextStyle(fontSize: 12, height: 1.4, color: AuthColors.muted),
        ),
        if (skippable) ...[
          const SizedBox(height: 14),
          const Text(
            'You can skip this and add it later from your profile.',
            style: TextStyle(fontSize: 12, color: AuthColors.muted),
          ),
        ],
      ],
    );
  }
}

class _PermissionStep extends StatelessWidget {
  final int step;
  final IconData icon;
  final String title;
  final String subtitle;
  final IconData mockIcon;
  final String mockTitle;
  final String mockSubtitle;

  const _PermissionStep({
    required this.step,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.mockIcon,
    required this.mockTitle,
    required this.mockSubtitle,
  });

  @override
  Widget build(BuildContext context) {
    return _StepScroll(
      children: [
        const SizedBox(height: 6),
        Center(
          child: SizedBox(
            width: 210,
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // soft glow behind the icon
                Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AuthColors.violetGlow.withValues(alpha: 0.35),
                        AuthColors.violetGlow.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
                _Pulse(
                  minScale: 0.97,
                  maxScale: 1.04,
                  duration: const Duration(milliseconds: 2200),
                  child: SizedBox(
                    width: 108,
                    height: 108,
                    child: GlassPanel(
                      radius: 54,
                      child: Center(
                        child: Icon(icon, size: 44, color: AuthColors.ink),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 18,
                  child: _Pulse(
                    minScale: 0.7,
                    maxScale: 1.2,
                    minOpacity: 0.3,
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 22,
                      color: AuthColors.violetGlow,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 22,
                  left: 14,
                  child: _Pulse(
                    minScale: 0.7,
                    maxScale: 1.2,
                    minOpacity: 0.3,
                    duration: const Duration(milliseconds: 2300),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 15,
                      color: AuthColors.pinkGlow,
                    ),
                  ),
                ),
                Positioned(
                  top: 44,
                  left: 8,
                  child: _Pulse(
                    minScale: 0.7,
                    maxScale: 1.2,
                    minOpacity: 0.3,
                    duration: const Duration(milliseconds: 1900),
                    child: const Icon(
                      Icons.star_rounded,
                      size: 11,
                      color: AuthColors.violetGlow,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _StepHeader(step: step, title: title, subtitle: subtitle),
        // Mock notification slides in with a springy curve
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 40 * (1 - t)),
              child: child,
            ),
          ),
          child: Transform.rotate(
            angle: -0.02,
            child: GlassPanel(
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: AuthColors.ink,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(mockIcon, size: 20, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mockTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AuthColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          mockSubtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AuthColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'now',
                    style: TextStyle(fontSize: 11, color: AuthColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}