import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';
import 'package:mm/features/community/data/datasources/follows_data_source.dart';
import 'package:mm/features/community/presentation/pages/user_profile_page.dart';
import 'package:mm/features/community/presentation/widgets/community_ui.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart'
    show AuthorAvatar;
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

class FollowListPage extends StatefulWidget {
  final String userId;
  final String? handle;
  final int initialTab; // 0 followers, 1 following

  const FollowListPage({
    super.key,
    required this.userId,
    this.handle,
    this.initialTab = 0,
  });

  @override
  State<FollowListPage> createState() => _FollowListPageState();
}

class _FollowListPageState extends State<FollowListPage> {
  final _client = Supabase.instance.client;
  late final _follows = FollowsDataSource(client: _client);
  late final _community = CommunityDataSource(client: _client);
  late int _tab = widget.initialTab;

  List<PersonResult> _followers = [];
  List<PersonResult> _following = [];
  Set<String> _mine = {};
  bool _loading = true;
  bool _failed = false;

  String get _me => _client.auth.currentUser!.id;
  bool get _isOwnList => widget.userId == _me;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      final r = await Future.wait<List<PersonResult>>([
        _follows.getFollowers(widget.userId),
        _follows.getFollowing(widget.userId),
      ]);
      final ids = {...r[0].map((p) => p.id), ...r[1].map((p) => p.id)}.toList();
      final mine = await _follows.followedAmong(ids);
      if (!mounted) return;
      setState(() {
        _followers = r[0];
        _following = r[1];
        _mine = mine;
        _loading = false;
        _failed = false;
      });
    } catch (e) {
      debugPrint('Follow lists failed: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _toggle(PersonResult p) async {
    final follow = !_mine.contains(p.id);
    HapticFeedback.selectionClick();
    setState(() => follow ? _mine.add(p.id) : _mine.remove(p.id));
    try {
      await _community.setFollowing(_me, p.id, follow);
    } catch (_) {
      if (mounted) {
        setState(() => follow ? _mine.remove(p.id) : _mine.add(p.id));
        showAuthError(context, 'Could not update follow');
      }
    }
  }

  Future<void> _openProfile(PersonResult p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfilePage(userId: p.id)),
    );
    _load(silent: true);
  }

  Widget _tile(PersonResult p, int index) {
    final isMe = p.id == _me;
    final following = _mine.contains(p.id);
    return OutfitAppear(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: OutfitPressable(
          onTap: () => _openProfile(p),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: outfitGlass(radius: 26),
            child: Row(
              children: [
                AuthorAvatar(url: p.avatarUrl, size: 52, ring: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AuthColors.ink,
                        ),
                      ),
                      Text(
                        '@${p.handle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: AuthColors.muted),
                      ),
                    ],
                  ),
                ),
                if (!isMe)
                  GestureDetector(
                    onTap: () => _toggle(p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: following
                            ? Colors.white.withValues(alpha: 0.85)
                            : AuthColors.ink,
                        border: Border.all(
                          color: following
                              ? AuthColors.ink.withValues(alpha: 0.15)
                              : AuthColors.ink,
                        ),
                      ),
                      child: Text(
                        following ? 'Following' : 'Follow',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: following ? AuthColors.ink : Colors.white,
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

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AuthColors.ink));
    }
    if (_failed) {
      return OutfitEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Couldn\'t load the list',
        subtitle: 'Check your connection and try again.',
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    final list = _tab == 0 ? _followers : _following;
    if (list.isEmpty) {
      return OutfitEmptyState(
        icon: Icons.people_alt_rounded,
        title: _tab == 0 ? 'No followers yet' : 'Not following anyone yet',
        subtitle: _tab == 0
            ? (_isOwnList
            ? 'Share your looks and people will find you.'
            : 'Be the first to follow.')
            : (_isOwnList
            ? 'Follow people to see their looks in your feed.'
            : 'Nobody here yet.'),
      );
    }
    return RefreshIndicator(
      color: AuthColors.ink,
      backgroundColor: Colors.white,
      onRefresh: () => _load(silent: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: list.length,
        itemBuilder: (context, i) => _tile(list[i], i),
      ),
    );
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
                  eyebrow: widget.handle == null ? 'Connections' : '@${widget.handle}',
                  title: 'People',
                  onBack: () => Navigator.pop(context),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                child: GlassSegmented(
                  labels: [
                    'Followers · ${_followers.length}',
                    'Following · ${_following.length}',
                  ],
                  index: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }
}