import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';
import 'package:mm/features/community/presentation/pages/create_post_page.dart';
import 'package:mm/features/community/presentation/pages/post_detail_page.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

/// 3-column thumbnail grid of posts, used on both own and other profiles.
class PostsGrid extends StatelessWidget {
  final List<Post> posts;
  final ValueChanged<Post> onTap;

  const PostsGrid({super.key, required this.posts, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.8,
      ),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return OutfitAppear(
          index: index,
          child: OutfitPressable(
            onTap: () => onTap(post),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A5B3FA0),
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: post.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AuthColors.lilac.withValues(alpha: 0.25),
                      ),
                    ),
                    if (post.likesCount > 0)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.favorite_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${post.likesCount}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "12 followers · 8 following" for the signed-in user.
class OwnFollowCountsText extends StatefulWidget {
  final String userId;

  const OwnFollowCountsText({super.key, required this.userId});

  @override
  State<OwnFollowCountsText> createState() => _OwnFollowCountsTextState();
}

class _OwnFollowCountsTextState extends State<OwnFollowCountsText> {
  final _source = CommunityDataSource(client: Supabase.instance.client);
  int _followers = 0;
  int _following = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final counts = await _source.getFollowCounts(widget.userId);
      if (!mounted) return;
      setState(() {
        _followers = counts.followers;
        _following = counts.following;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '$_followers followers  ·  $_following following',
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AuthColors.muted,
        ),
      ),
    );
  }
}

/// "My Looks": the signed-in user's posts, with a New Post button.
class OwnLooksSection extends StatefulWidget {
  final String userId;

  const OwnLooksSection({super.key, required this.userId});

  @override
  State<OwnLooksSection> createState() => _OwnLooksSectionState();
}

class _OwnLooksSectionState extends State<OwnLooksSection> {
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
      final posts = await _source.getPosts(
        myId: widget.userId,
        scope: FeedScope.user,
        userId: widget.userId,
      );
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _newPost() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreatePostPage()),
    );
    if (created == true) _load();
  }

  Future<void> _openPost(Post post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PostDetailPage(post: post)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'My looks',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
            ),
            GestureDetector(
              onTap: _newPost,
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: outfitGlass(radius: 20),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 18, color: AuthColors.ink),
                    SizedBox(width: 4),
                    Text(
                      'New post',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AuthColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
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
                    child: const Icon(
                      Icons.grid_view_rounded,
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Share your first look',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Post a try-on or an outfit collage\nand let the community see it.',
                    textAlign: TextAlign.center,
                    style: AuthText.subtitle,
                  ),
                ],
              ),
            ),
          )
        else
          PostsGrid(posts: _posts, onTap: _openPost),
      ],
    );
  }
}