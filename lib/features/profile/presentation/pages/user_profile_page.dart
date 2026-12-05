import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';
import 'package:mm/features/community/presentation/pages/post_detail_page.dart';
import 'package:mm/features/community/presentation/widgets/boards_ui.dart';
import 'package:mm/features/community/presentation/widgets/community_ui.dart';
import 'package:mm/features/community/presentation/widgets/profile_community_section.dart';
import 'package:mm/features/messages/data/messages_data_source.dart';
import 'package:mm/features/messages/presentation/pages/chat_page.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/profile/data/datasources/profile_extras_data_source.dart';
import 'package:mm/features/profile/presentation/widgets/profile_widgets.dart';

class UserProfilePage extends StatefulWidget {
  final String userId;

  const UserProfilePage({super.key, required this.userId});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  final _client = Supabase.instance.client;
  late final _source = CommunityDataSource(client: _client);
  late final _extrasSource = ProfileExtrasDataSource(client: _client);
  late final _messages = MessagesDataSource(client: _client);
  String get _myId => _client.auth.currentUser!.id;

  AuthorProfile? _author;
  ProfileExtras _extras = const ProfileExtras();
  List<Post> _posts = [];
  int _followers = 0;
  int _following = 0;
  bool _isFollowing = false;
  bool _loading = true;
  bool _failed = false;
  bool _followBusy = false;
  bool _messageBusy = false;
  int _tab = 0; // 0 Looks, 1 Boards

  bool get _isOwn => widget.userId == _myId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<dynamic>([
        _source.getAuthor(widget.userId),
        _source.getFollowCounts(widget.userId),
        _source.isFollowing(_myId, widget.userId),
        _source.getPosts(myId: _myId, scope: FeedScope.user, userId: widget.userId),
        _extrasSource.getPublic(widget.userId).catchError((Object e) {
          debugPrint('Profile extras failed (run the SQL migration?): $e');
          return const ProfileExtras();
        }),
      ]);
      if (!mounted) return;
      final counts = results[1] as ({int followers, int following});
      setState(() {
        _author = results[0] as AuthorProfile?;
        _followers = counts.followers;
        _following = counts.following;
        _isFollowing = results[2] as bool;
        _posts = results[3] as List<Post>;
        _extras = results[4] as ProfileExtras;
        _loading = false;
        _failed = false;
      });
    } catch (e) {
      debugPrint('Profile load failed: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _toggleFollow() async {
    if (_followBusy) return;
    final follow = !_isFollowing;
    setState(() {
      _followBusy = true;
      _isFollowing = follow;
      _followers += follow ? 1 : -1;
    });
    try {
      await _source.setFollowing(_myId, widget.userId, follow);
      await _load();
    } catch (_) {
      if (mounted) {
        setState(() {
          _isFollowing = !follow;
          _followers += follow ? -1 : 1;
        });
        showAuthError(context, 'Could not update follow');
      }
    } finally {
      if (mounted) setState(() => _followBusy = false);
    }
  }

  Future<void> _message() async {
    if (_messageBusy) return;
    setState(() => _messageBusy = true);
    try {
      final cid = await _messages.startConversation(widget.userId);
      if (!mounted) return;
      final a = _author;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatPage(
            conversationId: cid,
            other: PersonResult(
              id: widget.userId,
              name: a?.name,
              username: a?.handle,
              avatarUrl: a?.facePhotoUrl,
              isPrivate: a?.isPrivate ?? false,
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) showAuthError(context, 'Could not open the chat: $e');
    } finally {
      if (mounted) setState(() => _messageBusy = false);
    }
  }

  Future<void> _openPost(Post post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PostDetailPage(post: post)),
    );
    _load();
  }

  Widget _panelMessage(IconData icon, String title, String subtitle) {
    return GlassPanel(
      radius: 28,
      padding: const EdgeInsets.all(26),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AuthColors.ink,
                boxShadow: [
                  BoxShadow(
                    color: AuthColors.violetGlow.withValues(alpha: 0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(icon, size: 26, color: Colors.white),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AuthColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: AuthText.subtitle),
          ],
        ),
      ),
    );
  }

  Widget _looks() {
    if (_posts.isEmpty) {
      return _panelMessage(
        Icons.grid_view_rounded,
        'No posts yet',
        'Looks they share will appear here.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Looks',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 26,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
        const SizedBox(height: 14),
        PostsGrid(posts: _posts, onTap: _openPost),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final author = _author;
    final locked = author != null && author.isPrivate && !_isFollowing && !_isOwn;

    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AuthColors.ink))
              : _failed
              ? Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AuthGlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
              ),
              Expanded(
                child: OutfitEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Couldn\'t load this profile',
                  subtitle: 'Check your connection and try again.',
                  actionLabel: 'Try again',
                  onAction: () {
                    setState(() => _loading = true);
                    _load();
                  },
                ),
              ),
            ],
          )
              : RefreshIndicator(
            color: AuthColors.ink,
            backgroundColor: Colors.white,
            onRefresh: _load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
              child: AuthFadeIn(
                child: Column(
                  children: [
                    ProfileHero(
                      bannerUrl: _extras.bannerUrl,
                      avatarUrl: author?.facePhotoUrl,
                      name: author?.name,
                      username: author?.handle,
                      extras: _extras,
                      isPrivate: author?.isPrivate ?? false,
                      leading: AuthGlassIconButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ProfileStatsPanel(
                      stats: [
                        ProfileStat('Posts', locked ? null : _posts.length),
                        ProfileStat('Followers', _followers),
                        ProfileStat('Following', _following),
                      ],
                    ),
                    if (!_isOwn) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: _isFollowing
                                ? OutfitGlassButton(
                              label: 'Following',
                              icon: Icons.check_rounded,
                              onTap: () {
                                if (!_followBusy) _toggleFollow();
                              },
                            )
                                : AuthPrimaryButton(
                              label: 'Follow',
                              loading: _followBusy,
                              onPressed: _toggleFollow,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: OutfitGlassButton(
                              label: _messageBusy ? '…' : 'Message',
                              icon: Icons.chat_bubble_outline_rounded,
                              onTap: _message,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    if (locked)
                      _panelMessage(
                        Icons.lock_outline_rounded,
                        'This account is private',
                        'Follow to see their looks and boards.',
                      )
                    else ...[
                      GlassSegmented(
                        labels: const ['Looks', 'Boards'],
                        icons: const [
                          Icons.grid_view_rounded,
                          Icons.dashboard_rounded,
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
                            child: _tab == 0
                                ? _looks()
                                : BoardsSection(
                              ownerId: widget.userId,
                              isOwn: _isOwn,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}