import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart'
    show AuthorAvatar;
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/profile/data/datasources/profile_data_source.dart';
import 'package:mm/features/profile/data/datasources/profile_extras_data_source.dart';
import 'package:mm/features/profile/presentation/widgets/profile_widgets.dart';

final _usernameRegex = RegExp(r'^[a-z0-9._]{3,30}$');

enum _U { same, invalid, checking, ok, taken }

class EditProfilePage extends StatefulWidget {
  final String userId;
  final ProfileInfo? info;
  final ProfileExtras extras;
  final ProfileDataSourceImpl dataSource;
  final ProfileExtrasDataSource extrasSource;

  const EditProfilePage({
    super.key,
    required this.userId,
    required this.info,
    required this.extras,
    required this.dataSource,
    required this.extrasSource,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final _name = TextEditingController(text: widget.info?.name);
  late final _username = TextEditingController(text: widget.info?.username);
  late final _bio = TextEditingController(text: widget.extras.bio);
  late final _instagram = TextEditingController(text: widget.extras.instagram);
  late final _tiktok = TextEditingController(text: widget.extras.tiktok);
  late final _pinterest = TextEditingController(text: widget.extras.pinterest);
  late final _website = TextEditingController(text: widget.extras.website);
  late final List<TextEditingController> _all = [
    _name, _username, _bio, _instagram, _tiktok, _pinterest, _website,
  ];

  final _picker = ImagePicker();
  File? _faceFile;
  File? _bodyFile;
  File? _bannerFile;
  bool _removeBanner = false;

  _U _status = _U.same;
  Timer? _usernameTimer;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in _all) {
      c.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _usernameTimer?.cancel();
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  String _orEmpty(String? s) => s ?? '';

  bool get _dirty =>
      _name.text.trim() != _orEmpty(widget.info?.name) ||
          _username.text.trim() != _orEmpty(widget.info?.username) ||
          _bio.text.trim() != _orEmpty(widget.extras.bio) ||
          _instagram.text.trim() != _orEmpty(widget.extras.instagram) ||
          _tiktok.text.trim() != _orEmpty(widget.extras.tiktok) ||
          _pinterest.text.trim() != _orEmpty(widget.extras.pinterest) ||
          _website.text.trim() != _orEmpty(widget.extras.website) ||
          _faceFile != null ||
          _bodyFile != null ||
          _bannerFile != null ||
          _removeBanner;

  bool get _canSave =>
      _dirty &&
          !_saving &&
          _name.text.trim().isNotEmpty &&
          _status != _U.invalid &&
          _status != _U.taken &&
          _status != _U.checking;

  void _onUsernameChanged(String v) {
    _usernameTimer?.cancel();
    final u = v.trim().toLowerCase();
    if (u == _orEmpty(widget.info?.username)) {
      setState(() => _status = _U.same);
      return;
    }
    if (!_usernameRegex.hasMatch(u)) {
      setState(() => _status = _U.invalid);
      return;
    }
    setState(() => _status = _U.checking);
    _usernameTimer = Timer(const Duration(milliseconds: 450), () async {
      try {
        final taken = await widget.extrasSource.isUsernameTaken(u, widget.userId);
        if (!mounted || _username.text.trim().toLowerCase() != u) return;
        setState(() => _status = taken ? _U.taken : _U.ok);
      } catch (_) {
        if (mounted) setState(() => _status = _U.ok);
      }
    });
  }

  Future<File?> _pick({double maxW = 1000, double maxH = 1400}) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: maxW,
      maxHeight: maxH,
      imageQuality: 88,
    );
    return picked == null ? null : File(picked.path);
  }

  Future<void> _pickFace() async {
    final f = await _pick();
    if (f != null) setState(() => _faceFile = f);
  }

  Future<void> _pickBody() async {
    final f = await _pick();
    if (f != null) setState(() => _bodyFile = f);
  }

  Future<void> _pickBanner() async {
    final f = await _pick(maxW: 1600, maxH: 900);
    if (f != null) {
      setState(() {
        _bannerFile = f;
        _removeBanner = false;
      });
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final username = _username.text.trim().toLowerCase();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_faceFile != null) {
        await widget.dataSource.uploadAvatarPhoto(
          userId: widget.userId,
          file: _faceFile!,
          isFace: true,
        );
      }
      if (_bodyFile != null) {
        await widget.dataSource.uploadAvatarPhoto(
          userId: widget.userId,
          file: _bodyFile!,
          isFace: false,
        );
      }
      if (_bannerFile != null) {
        await widget.extrasSource.uploadBanner(widget.userId, _bannerFile!);
      } else if (_removeBanner) {
        await widget.extrasSource.clearBanner(widget.userId);
      }
      await widget.dataSource.updateProfile(
        userId: widget.userId,
        name: name,
        username: username,
      );
      await widget.extrasSource.update(
        widget.userId,
        bio: _bio.text,
        instagram: _instagram.text,
        tiktok: _tiktok.text,
        pinterest: _pinterest.text,
        website: _website.text,
      );
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save: $e';
        });
      }
    }
  }

  Future<bool?> _confirmDiscard() {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Discard changes?',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
        content: const Text(
          'You have unsaved changes to your profile.',
          style: TextStyle(color: AuthColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep editing', style: TextStyle(color: AuthColors.muted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AuthColors.ink,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: const Text('Discard', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ───────── UI ─────────

  Widget _bannerGradient() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AuthColors.lilac, AuthColors.pink, AuthColors.sky],
      ),
    ),
    child: Center(
      child: Icon(
        Icons.auto_awesome_rounded,
        color: Colors.white.withValues(alpha: 0.8),
        size: 30,
      ),
    ),
  );

  Widget _bannerImage() {
    if (_bannerFile != null) {
      return Image.file(_bannerFile!, fit: BoxFit.cover);
    }
    final url = widget.extras.bannerUrl;
    if (!_removeBanner && url != null) {
      return CachedNetworkImage(imageUrl: url, fit: BoxFit.cover);
    }
    return _bannerGradient();
  }

  bool get _hasBanner =>
      _bannerFile != null || (!_removeBanner && widget.extras.bannerUrl != null);

  Widget _glassPill(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: outfitGlass(radius: 19),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AuthColors.ink),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AuthColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatarPicker() {
    const size = 104.0;
    final url = widget.info?.facePhotoUrl ?? widget.info?.bodyPhotoUrl;
    return GestureDetector(
      onTap: _pickFace,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(4.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AuthColors.violetGlow, AuthColors.pinkGlow],
              ),
              boxShadow: [
                BoxShadow(
                  color: AuthColors.violetGlow.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: ClipOval(
                child: _faceFile != null
                    ? Image.file(
                  _faceFile!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                )
                    : AuthorAvatar(url: url, size: size),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AuthColors.ink,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const Icon(Icons.photo_camera_rounded, size: 15, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    const bannerH = 160.0;
    return SizedBox(
      height: bannerH + 52,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: bannerH,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(color: Color(0x225B3FA0), blurRadius: 26, offset: Offset(0, 12)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: SizedBox.expand(child: _bannerImage()),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Row(
              children: [
                if (_hasBanner) ...[
                  _glassPill(Icons.delete_outline_rounded, 'Remove', () {
                    setState(() {
                      _bannerFile = null;
                      _removeBanner = true;
                    });
                  }),
                  const SizedBox(width: 8),
                ],
                _glassPill(Icons.photo_camera_rounded, 'Banner', _pickBanner),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: bannerH - 52,
            child: Center(child: _avatarPicker()),
          ),
        ],
      ),
    );
  }

  Widget _statusLine() {
    switch (_status) {
      case _U.checking:
        return const Text('Checking…', style: TextStyle(fontSize: 12, color: AuthColors.muted));
      case _U.ok:
        return const Row(
          children: [
            Icon(Icons.check_circle_rounded, size: 14, color: AuthColors.ink),
            SizedBox(width: 5),
            Text('Username is available', style: TextStyle(fontSize: 12, color: AuthColors.ink)),
          ],
        );
      case _U.taken:
        return const Text(
          'That username is already taken',
          style: TextStyle(fontSize: 12, color: AuthColors.error),
        );
      case _U.invalid:
        return const Text(
          '3-30 characters: a-z, 0-9, dots and underscores',
          style: TextStyle(fontSize: 12, color: AuthColors.error),
        );
      case _U.same:
        return const Text(
          'Lowercase letters, numbers, dots and underscores',
          style: TextStyle(fontSize: 12, color: AuthColors.muted),
        );
    }
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(left: 8, bottom: 10, top: 20),
    child: Text(
      t.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
        color: AuthColors.muted,
      ),
    ),
  );

  Widget _bodyPhotoTile() {
    final url = widget.info?.bodyPhotoUrl;
    return GestureDetector(
      onTap: _pickBody,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 66,
              height: 88,
              child: _bodyFile != null
                  ? Image.file(_bodyFile!, fit: BoxFit.cover)
                  : url != null
                  ? CachedNetworkImage(imageUrl: url, fit: BoxFit.cover)
                  : Container(
                color: AuthColors.lilac.withValues(alpha: 0.35),
                child: const Icon(
                  Icons.accessibility_new_rounded,
                  color: AuthColors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Try-on photo',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AuthColors.ink,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'A full-body photo used for virtual try-on. Only you can see it.',
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: AuthColors.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AuthColors.muted),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _canSave;
    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final discard = await _confirmDiscard();
        if (discard == true && context.mounted) Navigator.pop(context);
      },
      child: AuthBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                  child: OutfitPageHeader(
                    eyebrow: 'Your profile',
                    title: 'Edit profile',
                    onBack: () => Navigator.maybePop(context),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: AuthFadeIn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _header(),
                          _sectionTitle('About you'),
                          GlassPanel(
                            radius: 28,
                            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GlassTextField(
                                  label: 'Name',
                                  hint: 'Your name',
                                  controller: _name,
                                  textInputAction: TextInputAction.next,
                                ),
                                const SizedBox(height: 16),
                                GlassTextField(
                                  label: 'Username',
                                  hint: 'username',
                                  controller: _username,
                                  prefixText: '@ ',
                                  maxLength: 30,
                                  onChanged: _onUsernameChanged,
                                ),
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: _statusLine(),
                                ),
                                const SizedBox(height: 16),
                                GlassTextField(
                                  label: 'Bio',
                                  hint: 'Tell people about your style…',
                                  controller: _bio,
                                  maxLines: 4,
                                  maxLength: 160,
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 6, right: 4),
                                    child: Text(
                                      '${_bio.text.length}/160',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AuthColors.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _sectionTitle('Links'),
                          GlassPanel(
                            radius: 28,
                            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                            child: Column(
                              children: [
                                GlassTextField(
                                  hint: 'Instagram username',
                                  controller: _instagram,
                                  prefixIcon: Icons.photo_camera_outlined,
                                ),
                                const SizedBox(height: 10),
                                GlassTextField(
                                  hint: 'TikTok username',
                                  controller: _tiktok,
                                  prefixIcon: Icons.music_note_rounded,
                                ),
                                const SizedBox(height: 10),
                                GlassTextField(
                                  hint: 'Pinterest username',
                                  controller: _pinterest,
                                  prefixIcon: Icons.push_pin_outlined,
                                ),
                                const SizedBox(height: 10),
                                GlassTextField(
                                  hint: 'Website',
                                  controller: _website,
                                  prefixIcon: Icons.language_rounded,
                                  keyboardType: TextInputType.url,
                                ),
                              ],
                            ),
                          ),
                          _sectionTitle('Photos'),
                          GlassPanel(
                            radius: 28,
                            padding: const EdgeInsets.all(16),
                            child: _bodyPhotoTile(),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            child: _error == null
                                ? const SizedBox(width: double.infinity)
                                : Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AuthColors.error,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: (canSave || _saving) ? 1 : 0.4,
                    child: IgnorePointer(
                      ignoring: !canSave,
                      child: AuthPrimaryButton(
                        label: 'Save changes',
                        loading: _saving,
                        onPressed: _save,
                      ),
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
}