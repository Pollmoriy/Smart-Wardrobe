import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/core/theme/app_theme.dart';
import 'package:mm/features/auth/presentation/bloc/auth_bloc/auth_bloc.dart';
import 'package:mm/core/widgets/decorative.dart';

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

final _usernameRegex = RegExp(r'^[a-z0-9._]{3,30}$');

class OnboardingFlowPage extends StatefulWidget {
  const OnboardingFlowPage({super.key});

  @override
  State<OnboardingFlowPage> createState() => _OnboardingFlowPageState();
}

class _OnboardingFlowPageState extends State<OnboardingFlowPage> {
  final PageController _controller = PageController();
  int _step = 0;
  static const _totalSteps = 8;

  String? _gender;
  final _usernameController = TextEditingController();
  String? _usernameError;
  DateTime? _dateOfBirth;
  final Set<String> _selectedStyles = {};
  File? _facePhoto;
  File? _bodyPhoto;
  bool _isBusy = false;

  void _goTo(int step) {
    setState(() => _step = step);
    _controller.animateToPage(
      step,
      duration: const Duration(milliseconds: 350),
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
        return _dateOfBirth != null;
      case 3:
        return _selectedStyles.isNotEmpty;
      case 4:
        return _facePhoto != null;
      default:
        return true; // body photo, notifications, location are all skippable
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
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.mutedColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _sourceOption(
                    icon: Icons.photo_library_outlined,
                    label: "Gallery",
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
                    label: "Camera",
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
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.mutedColor.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 32, color: AppTheme.secondaryColor),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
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
        await client.storage
            .from('avatars')
            .upload(
          path,
          _facePhoto!,
          fileOptions: const FileOptions(upsert: true),
        );
        faceUrl = client.storage.from('avatars').getPublicUrl(path);
      }

      String? bodyUrl;
      if (_bodyPhoto != null) {
        final path = 'bodies/$userId.jpg';
        await client.storage
            .from('avatars')
            .upload(
          path,
          _bodyPhoto!,
          fileOptions: const FileOptions(upsert: true),
        );
        bodyUrl = client.storage.from('avatars').getPublicUrl(path);
      }

      await client
          .from('users')
          .update({
        'gender': _gender,
        'username': _usernameController.text.trim(),
        'date_of_birth': _dateOfBirth!.toIso8601String().split('T').first,
        'style_preferences': _selectedStyles.toList(),
        if (faceUrl != null) 'face_photo_url': faceUrl,
        if (bodyUrl != null) 'body_photo_url': bodyUrl,
        'onboarding_completed': true,
      })
          .eq('id', userId);

      if (mounted) {
        context.read<AuthBloc>().add(AuthCheckRequested());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Something went wrong: $e'),
            backgroundColor: AppTheme.secondaryColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  if (_step > 0)
                    GestureDetector(
                      onTap: () => _goTo(_step - 1),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.mutedColor.withValues(alpha: 0.8),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: AppTheme.secondaryColor,
                        ),
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      children: List.generate(_totalSteps, (i) {
                        final active = i <= _step;
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            height: 5,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppTheme.primaryColor
                                  : AppTheme.mutedColor.withValues(
                                alpha: 0.5,
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  if (_step == 0) ...[
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
                      child: Text(
                        'Log out',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _GenderStep(
                    selected: _gender,
                    onSelected: (g) => setState(() => _gender = g),
                  ),
                  _UsernameStep(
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
                  _BirthdateStep(
                    value: _dateOfBirth,
                    onChanged: (d) => setState(() => _dateOfBirth = d),
                  ),
                  _StyleStep(
                    selected: _selectedStyles,
                    onToggle: (style) => setState(() {
                      _selectedStyles.contains(style)
                          ? _selectedStyles.remove(style)
                          : _selectedStyles.add(style);
                    }),
                  ),
                  _PhotoStep(
                    title: 'Face Pic',
                    subtitle:
                    'Add a clear photo of your face — this helps us build your avatar for virtual try-on.',
                    photo: _facePhoto,
                    onTap: () => _showImageSourceSheet(
                          (f) => setState(() => _facePhoto = f),
                    ),
                    skippable: false,
                  ),
                  _PhotoStep(
                    title: 'Body Pic',
                    subtitle:
                    'Snap a full body photo, head to toe, with nobody else in the frame.',
                    photo: _bodyPhoto,
                    onTap: () => _showImageSourceSheet(
                          (f) => setState(() => _bodyPhoto = f),
                    ),
                    skippable: true,
                  ),
                  const _PermissionStep(
                    icon: Icons.notifications_active_rounded,
                    title: 'Get notified about\ndaily outfit tips',
                    subtitle:
                    'We\'ll send you gentle reminders and styling suggestions — you can turn this off anytime.',
                    mockIcon: Icons.auto_awesome_rounded,
                    mockTitle: 'Smart Wardrobe',
                    mockSubtitle: '✨ Try a boho look today',
                  ),
                  const _PermissionStep(
                    icon: Icons.location_on_rounded,
                    title: 'Dress for the\nweather near you',
                    subtitle:
                    'We use your location to suggest outfits that match the weather. Skip if you\'d rather not share it.',
                    mockIcon: Icons.wb_sunny_rounded,
                    mockTitle: 'Today near you',
                    mockSubtitle: '22°C · Sunny, light layers work best',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (_canContinue && !_isBusy)
                      ? _onContinuePressed
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    disabledBackgroundColor: AppTheme.mutedColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isBusy
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : Text(
                    _step < _totalSteps - 1 ? 'Continue' : 'Finish',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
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

class _GenderStep extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelected;

  const _GenderStep({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(
            'What\'s your gender?',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Text(
            'We ask this to personalize your styling experience.',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 28),
          ...kGenderOptions.map((option) {
            final isSelected = selected == option;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => onSelected(option),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.primaryColor : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primaryColor
                          : AppTheme.mutedColor.withValues(alpha: 0.8),
                    ),
                  ),
                  child: Text(
                    option,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(
            'Create a username',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Text(
            'You can change this anytime.',
            style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: controller,
            onChanged: onChanged,
            maxLength: 30,
            style: TextStyle(fontSize: 16, color: AppTheme.textPrimary),
            decoration: InputDecoration(
              hintText: 'username',
              errorText: error,
              counterText: '${controller.text.length}/30',
            ),
          ),
          Text(
            'Only lowercase letters (a-z), numbers, dots and underscores.',
            style: TextStyle(fontSize: 12, color: AppTheme.textLight),
          ),
        ],
      ),
    );
  }
}

class _BirthdateStep extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  const _BirthdateStep({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(
            'Add your date of birth',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 10),
          Text(
            "This won't be part of your profile, but we need to make sure you're at least 13 years old.",
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate:
                value ?? DateTime.now().subtract(const Duration(days: 6570)),
                firstDate: DateTime(1940),
                lastDate: DateTime.now(),
              );
              if (picked != null) onChanged(picked);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.mutedColor.withValues(alpha: 0.8),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    value == null
                        ? 'Select a date'
                        : '${value!.day}/${value!.month}/${value!.year}',
                    style: TextStyle(
                      fontSize: 16,
                      color: value == null
                          ? AppTheme.textLight
                          : AppTheme.textPrimary,
                    ),
                  ),
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: AppTheme.secondaryColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StyleStep extends StatelessWidget {
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  const _StyleStep({required this.selected, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(
            'Which styles do you like?',
            style: Theme.of(context).textTheme.displaySmall,
          ),
          const SizedBox(height: 8),
          Text(
            'You can pick as many as you like.',
            style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.78,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.asset(
                                asset,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stack) =>
                                    Container(
                                      color: AppTheme.mutedColor.withValues(
                                        alpha: 0.4,
                                      ),
                                      child: const Icon(
                                        Icons.checkroom_rounded,
                                        color: AppTheme.textLight,
                                        size: 32,
                                      ),
                                    ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                          if (isSelected)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _PhotoStep extends StatelessWidget {
  final String title;
  final String subtitle;
  final File? photo;
  final VoidCallback onTap;
  final bool skippable;

  const _PhotoStep({
    required this.title,
    required this.subtitle,
    required this.photo,
    required this.onTap,
    required this.skippable,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(title, style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              height: 340,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppTheme.mutedColor.withValues(alpha: 0.8),
                ),
              ),
              child: photo != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.file(
                  photo!,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                ),
              )
                  : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.mutedColor.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.add_a_photo_outlined,
                      size: 36,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Tap to add photo',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (skippable) ...[
            const SizedBox(height: 12),
            Center(
              child: Text(
                'You can skip this and add it later from your profile.',
                style: TextStyle(fontSize: 12, color: AppTheme.textLight),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PermissionStep extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final IconData mockIcon;
  final String mockTitle;
  final String mockSubtitle;

  const _PermissionStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.mockIcon,
    required this.mockTitle,
    required this.mockSubtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Center(
            child: SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  DashedRing(
                    size: 138,
                    color: AppTheme.primaryColor.withValues(alpha: 0.4),
                  ),
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: AppTheme.mutedColor.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 38, color: AppTheme.secondaryColor),
                  ),
                  Positioned(
                    top: 4,
                    right: 10,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: AppTheme.secondaryColor.withValues(alpha: 0.7),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    left: 6,
                    child: Icon(
                      Icons.star_rounded,
                      size: 13,
                      color: AppTheme.secondaryColor.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(title, style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          Transform.rotate(
            angle: -0.02,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.inkColor.withValues(alpha: 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.highlightColor.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      mockIcon,
                      size: 18,
                      color: AppTheme.secondaryColor,
                    ),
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
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          mockSubtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}