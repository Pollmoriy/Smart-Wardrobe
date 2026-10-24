import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';
import 'package:mm/features/community/presentation/pages/post_detail_page.dart';
import 'package:mm/features/community/presentation/widgets/boards_ui.dart';
import 'package:mm/features/community/presentation/widgets/community_ui.dart';
import 'package:mm/features/community/presentation/widgets/profile_community_section.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/profile/data/datasources/profile_data_source.dart';
import 'package:mm/features/profile/data/datasources/profile_extras_data_source.dart';
import 'package:mm/features/profile/presentation/widgets/profile_widgets.dart';
import 'package:mm/features/settings/presentation/pages/settings_page.dart';
import 'package:mm/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:mm/features/community/presentation/pages/follow_list_page.dart';

final _usernameRegex = RegExp(r'^[a-z0-9._]{3,30}$');

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _client = Supabase.instance.client;
  late final _dataSource = ProfileDataSourceImpl(supabaseClient: _client);
  late final _extrasSource = ProfileExtrasDataSource(client: _client);
  late final _community = CommunityDataSource(client: _client);
  String get _userId => _client.auth.currentUser!.id;

  ProfileInfo? _info;
  ProfileStats? _stats;
  ProfileExtras _extras = const ProfileExtras();
  int _followers = 0;
  int _following = 0;
  int _postsCount = 0;
  bool _loading = true;
  bool _uploadingAvatar = false;
  bool _uploadingBanner = false;
  int _tab = 0; // 0 Looks, 1 Boards, 2 Saved

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final results = await Future.wait<dynamic>([
        _dataSource.getProfileInfo(_userId),
        _dataSource.getStats(_userId),
        _extrasSource.getOwn(_userId).catchError((_) => const ProfileExtras()),
        _community.getFollowCounts(_userId),
        _community
            .getPosts(myId: _userId, scope: FeedScope.user, userId: _userId)
            .then((p) => p.length)
            .catchError((_) => 0),
      ]);
      if (!mounted) return;
      final counts = results[3] as ({int followers, int following});
      setState(() {
        _info = results[0] as ProfileInfo;
        _stats = results[1] as ProfileStats;
        _extras = results[2] as ProfileExtras;
        _followers = counts.followers;
        _postsCount = results[4] as int;
        _following = counts.following;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String message) {
    if (mounted) showAuthError(context, message);
  }

  Future<void> _pickAvatar(bool isFace) async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1000,
      maxHeight: 1400,
      imageQuality: 88,
    );
    if (picked == null) return;
    setState(() => _uploadingAvatar = true);
    try {
      await _dataSource.uploadAvatarPhoto(
        userId: _userId,
        file: File(picked.path),
        isFace: isFace,
      );
      await _load(silent: true);
    } catch (e) {
      _toast('Could not update photo: $e');
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _pickBanner() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 900,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() => _uploadingBanner = true);
    try {
      await _extrasSource.uploadBanner(_userId, File(picked.path));
      await _load(silent: true);
    } catch (e) {
      _toast('Could not update banner: $e');
    } finally {
      if (mounted) setState(() => _uploadingBanner = false);
    }
  }

  Future<void> _removeBanner() async {
    try {
      await _extrasSource.clearBanner(_userId);
      await _load(silent: true);
    } catch (e) {
      _toast('Could not remove banner: $e');
    }
  }

  Future<void> _sheet(List<Widget> Function(BuildContext) children, String title) {
    return showModalBottomSheet<void>(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: OutfitSheetHandle()),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 14),
                ...children(sheetContext),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAvatarSheet() {
    _sheet(
          (c) => [
        GlassOptionTile(
          icon: Icons.face_rounded,
          title: 'Face photo',
          subtitle: 'Shown on your posts and profile',
          onTap: () {
            Navigator.pop(c);
            _pickAvatar(true);
          },
        ),
        const SizedBox(height: 10),
        GlassOptionTile(
          icon: Icons.accessibility_new_rounded,
          title: 'Body photo',
          subtitle: 'Used for virtual try-on',
          onTap: () {
            Navigator.pop(c);
            _pickAvatar(false);
          },
        ),
      ],
      'Update your photos',
    );
  }

  void _openBannerSheet() {
    _sheet(
          (c) => [
        GlassOptionTile(
          icon: Icons.photo_library_outlined,
          title: 'Choose new banner',
          subtitle: 'A wide photo works best',
          onTap: () {
            Navigator.pop(c);
            _pickBanner();
          },
        ),
        if (_extras.bannerUrl != null) ...[
          const SizedBox(height: 10),
          GlassOptionTile(
            icon: Icons.delete_outline_rounded,
            title: 'Remove banner',
            destructive: true,
            onTap: () {
              Navigator.pop(c);
              _removeBanner();
            },
          ),
        ],
      ],
      'Profile banner',
    );
  }

  Future<void> _openEditProfileSheet() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilePage(
          userId: _userId,
          info: _info,
          extras: _extras,
          dataSource: _dataSource,
          extrasSource: _extrasSource,
        ),
      ),
    );
    if (saved == true) _load(silent: true);
  }

  void _share() {
    final u = _info?.username;
    Clipboard.setData(
      ClipboardData(
        text: (u == null || u.isEmpty) ? 'Smart Wardrobe' : '@$u on Smart Wardrobe',
      ),
    );
    HapticFeedback.selectionClick();
    _toast('Profile handle copied');
  }

  Future<void> _openFollows(int tab) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FollowListPage(
          userId: _userId,
          handle: _info?.username,
          initialTab: tab,
        ),
      ),
    );
    _load(silent: true);
  }

  Widget _miniStat(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: outfitGlass(radius: 18),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AuthColors.violetGlow),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
      ],
    ),
  );

  Widget _tabContent() {
    switch (_tab) {
      case 1:
        return BoardsSection(ownerId: _userId, isOwn: true);
      case 2:
        return _SavedSection(userId: _userId);
      default:
        return OwnLooksSection(userId: _userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarUrl = _info?.facePhotoUrl ?? _info?.bodyPhotoUrl;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AuthColors.ink))
            : RefreshIndicator(
          color: AuthColors.ink,
          backgroundColor: Colors.white,
          onRefresh: () => _load(silent: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            child: AuthFadeIn(
              child: Column(
                children: [
                  ProfileHero(
                    bannerUrl: _extras.bannerUrl,
                    avatarUrl: avatarUrl,
                    name: _info?.name,
                    username: _info?.username,
                    extras: _extras,
                    uploadingAvatar: _uploadingAvatar,
                    uploadingBanner: _uploadingBanner,
                    onEditAvatar: _openAvatarSheet,
                    onEditBanner: _openBannerSheet,
                    trailing: AuthGlassIconButton(
                      icon: Icons.settings_outlined,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SettingsPage()),
                        );
                        _load(silent: true);
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  ProfileStatsPanel(
                    stats: [
                      ProfileStat('Posts', _postsCount),
                      ProfileStat(
                        'Followers',
                        _followers,
                        onTap: () => _openFollows(0),
                      ),
                      ProfileStat(
                        'Following',
                        _following,
                        onTap: () => _openFollows(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _miniStat(
                        Icons.checkroom_rounded,
                        '${_stats?.itemsCount ?? 0} items',
                      ),
                      const SizedBox(width: 8),
                      _miniStat(
                        Icons.auto_awesome_rounded,
                        '${_stats?.outfitsCount ?? 0} outfits',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: AuthPrimaryButton(
                          label: 'Edit profile',
                          loading: false,
                          onPressed: _openEditProfileSheet,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: OutfitGlassButton(
                          label: 'Share',
                          icon: Icons.ios_share_rounded,
                          onTap: _share,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  GlassSegmented(
                    labels: const ['Looks', 'Boards', 'Saved'],
                    icons: const [
                      Icons.grid_view_rounded,
                      Icons.dashboard_rounded,
                      Icons.bookmark_rounded,
                    ],
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.topLeft,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: KeyedSubtree(
                        key: ValueKey(_tab),
                        child: _tabContent(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Posts I bookmarked.
class _SavedSection extends StatefulWidget {
  final String userId;
  const _SavedSection({required this.userId});

  @override
  State<_SavedSection> createState() => _SavedSectionState();
}

class _SavedSectionState extends State<_SavedSection> {
  final _source = CommunityDataSource(client: Supabase.instance.client);
  List<Post> _posts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final posts = await _source.getPosts(myId: widget.userId, scope: FeedScope.saved);
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Post p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PostDetailPage(post: p)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Saved',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 26,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
        const SizedBox(height: 14),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: AuthColors.ink)),
          )
        else if (_posts.isEmpty)
          GlassPanel(
            radius: 28,
            padding: const EdgeInsets.all(26),
            child: const SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  Icon(Icons.bookmark_rounded, size: 34, color: AuthColors.violetGlow),
                  SizedBox(height: 12),
                  Text(
                    'Nothing saved yet',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tap the bookmark on a look to keep it here.',
                    textAlign: TextAlign.center,
                    style: AuthText.subtitle,
                  ),
                ],
              ),
            ),
          )
        else
          PostsGrid(posts: _posts, onTap: _open),
      ],
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  final String userId;
  final ProfileInfo? info;
  final ProfileExtras extras;
  final ProfileDataSourceImpl dataSource;
  final ProfileExtrasDataSource extrasSource;

  const _EditProfileSheet({
    required this.userId,
    required this.info,
    required this.extras,
    required this.dataSource,
    required this.extrasSource,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final _name = TextEditingController(text: widget.info?.name);
  late final _username = TextEditingController(text: widget.info?.username);
  late final _bio = TextEditingController(text: widget.extras.bio);
  late final _instagram = TextEditingController(text: widget.extras.instagram);
  late final _tiktok = TextEditingController(text: widget.extras.tiktok);
  late final _pinterest = TextEditingController(text: widget.extras.pinterest);
  late final _website = TextEditingController(text: widget.extras.website);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _username, _bio, _instagram, _tiktok, _pinterest, _website]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final username = _username.text.trim().toLowerCase();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter your name');
      return;
    }
    if (!_usernameRegex.hasMatch(username)) {
      setState(() => _error = 'Username: 3-30 characters, a-z, 0-9, dots and underscores');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (username != (widget.info?.username ?? '') &&
          await widget.extrasSource.isUsernameTaken(username, widget.userId)) {
        setState(() {
          _saving = false;
          _error = 'That username is already taken';
        });
        return;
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

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.3,
        color: AuthColors.muted,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        12,
        12,
        12 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Center(child: OutfitSheetHandle()),
                const SizedBox(height: 16),
                const Text(
                  'Edit profile',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 20),
                _label('ABOUT YOU'),
                GlassTextField(label: 'Name', hint: 'Your name', controller: _name),
                const SizedBox(height: 14),
                GlassTextField(
                  label: 'Username',
                  hint: 'username',
                  controller: _username,
                  prefixText: '@ ',
                  maxLength: 30,
                ),
                const SizedBox(height: 14),
                GlassTextField(
                  label: 'Bio',
                  hint: 'Tell people about your style…',
                  controller: _bio,
                  maxLines: 3,
                  maxLength: 160,
                  onChanged: (_) => setState(() {}),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6, right: 4),
                    child: Text(
                      '${_bio.text.length}/160',
                      style: const TextStyle(fontSize: 11.5, color: AuthColors.muted),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _label('LINKS'),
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
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: _error == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      _error!,
                      style: const TextStyle(fontSize: 12.5, color: AuthColors.error),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                AuthPrimaryButton(label: 'Save', loading: _saving, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}