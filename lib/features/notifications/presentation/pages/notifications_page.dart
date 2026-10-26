import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/presentation/pages/post_detail_page.dart';
import 'package:mm/features/community/presentation/pages/user_profile_page.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart'
    show AuthorAvatar, timeAgo;
import 'package:mm/features/notifications/data/notifications_data_source.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _client = Supabase.instance.client;
  late final _source = NotificationsDataSource(client: _client);
  late final _community = CommunityDataSource(client: _client);

  List<AppNotification> _items = [];
  Set<String> _newIds = {};
  bool _loading = true;
  bool _failed = false;

  String get _me => _client.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final items = await _source.getNotifications();
      if (!mounted) return;
      final fresh = items.where((n) => !n.read).map((n) => n.id).toSet();
      setState(() {
        _items = items;
        _newIds = fresh;
        _loading = false;
        _failed = false;
      });
      if (fresh.isNotEmpty) {
        // Keep the "New" highlight for this visit, clear the badge shortly after.
        Future.delayed(const Duration(milliseconds: 900), () {
          _source.markAllRead().catchError((_) {});
        });
      }
    } catch (e) {
      debugPrint('Notifications failed: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _open(AppNotification n) async {
    if (n.type == NotificationType.follow) {
      final id = n.actorId;
      if (id == null) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => UserProfilePage(userId: id)),
      );
      return;
    }
    final pid = n.postId;
    if (pid == null) return;
    try {
      final posts = await _community.getPosts(
        myId: _me,
        scope: FeedScope.user,
        userId: _me,
      );
      final match = posts.where((p) => p.id == pid).toList();
      if (!mounted) return;
      if (match.isEmpty) {
        showAuthError(context, 'This post is no longer available');
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PostDetailPage(post: match.first)),
      );
    } catch (_) {
      if (mounted) showAuthError(context, 'Could not open this post');
    }
  }

  IconData _iconFor(NotificationType t) {
    switch (t) {
      case NotificationType.follow:
        return Icons.person_add_alt_1_rounded;
      case NotificationType.like:
        return Icons.favorite_rounded;
      case NotificationType.save:
        return Icons.bookmark_rounded;
      case NotificationType.pin:
        return Icons.push_pin_rounded;
      case NotificationType.comment:
        return Icons.chat_bubble_rounded;
    }
  }

  Color _colorFor(NotificationType t) {
    switch (t) {
      case NotificationType.like:
        return AuthColors.pinkGlow;
      case NotificationType.follow:
        return AuthColors.violetGlow;
      default:
        return AuthColors.ink;
    }
  }

  Widget _tile(AppNotification n, int index) {
    final isNew = _newIds.contains(n.id);
    return OutfitAppear(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: OutfitPressable(
          onTap: () => _open(n),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: outfitGlass(radius: 26).copyWith(
              border: Border.all(
                color: isNew
                    ? AuthColors.violetGlow.withValues(alpha: 0.55)
                    : Colors.white.withValues(alpha: 0.95),
                width: isNew ? 1.6 : 1.2,
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AuthorAvatar(url: n.actor?.avatarUrl, size: 52, ring: isNew),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _colorFor(n.type),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Icon(_iconFor(n.type), size: 12, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.35,
                            color: AuthColors.ink,
                          ),
                          children: [
                            TextSpan(
                              text: '${n.actorHandle} ',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            TextSpan(text: n.action),
                            TextSpan(
                              text: '  ${timeAgo(n.createdAt)}',
                              style: const TextStyle(fontSize: 12, color: AuthColors.muted),
                            ),
                          ],
                        ),
                      ),
                      if (n.type == NotificationType.comment &&
                          n.body != null &&
                          n.body!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            n.body!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontStyle: FontStyle.italic,
                              color: AuthColors.muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (n.postImageUrl != null) ...[
                  const SizedBox(width: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: n.postImageUrl!,
                      width: 46,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                  ),
                ] else
                  const Icon(Icons.chevron_right_rounded, color: AuthColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 0, 10),
    child: Text(
      title.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
        color: AuthColors.muted,
      ),
    ),
  );

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AuthColors.ink));
    }
    if (_failed) {
      return OutfitEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Activity is unavailable',
        subtitle: 'Check your connection, or run the latest SQL migration.',
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    if (_items.isEmpty) {
      return const OutfitEmptyState(
        icon: Icons.notifications_none_rounded,
        title: 'No activity yet',
        subtitle: 'Likes, follows, saves, pins and comments will show up here.',
      );
    }
    final fresh = _items.where((n) => _newIds.contains(n.id)).toList();
    final earlier = _items.where((n) => !_newIds.contains(n.id)).toList();
    var i = 0;
    return RefreshIndicator(
      color: AuthColors.ink,
      backgroundColor: Colors.white,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (fresh.isNotEmpty) ...[
            _section('New'),
            for (final n in fresh) _tile(n, i++),
          ],
          if (earlier.isNotEmpty) ...[
            _section('Earlier'),
            for (final n in earlier) _tile(n, i++),
          ],
        ],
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
                  eyebrow: 'Activity',
                  title: 'Notifications',
                  onBack: () => Navigator.pop(context),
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