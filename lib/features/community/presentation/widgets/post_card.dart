import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';
import 'package:mm/features/community/presentation/widgets/board_sheets.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/community/presentation/widgets/board_sheets.dart';
String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return '${d.day}/${d.month}/${d.year}';
}

class AuthorAvatar extends StatelessWidget {
  final String? url;
  final double size;
  final bool ring;

  const AuthorAvatar({
    super.key,
    required this.url,
    this.size = 36,
    this.ring = false,
  });

  Widget _fill() {
    final hasUrl = url != null && url!.isNotEmpty;
    return ClipOval(
      child: hasUrl
          ? CachedNetworkImage(
        imageUrl: url!,
        fit: BoxFit.cover,
        errorWidget: (_, __, ___) => _placeholder(),
        placeholder: (_, __) => _placeholder(),
      )
          : _placeholder(),
    );
  }

  Widget _placeholder() => Container(
    color: AuthColors.lilac.withValues(alpha: 0.4),
    child: Center(
      child: Icon(
        Icons.person_rounded,
        size: size * 0.5,
        color: AuthColors.ink.withValues(alpha: 0.5),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!ring) return SizedBox(width: size, height: size, child: _fill());
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.045),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AuthColors.violetGlow, AuthColors.pinkGlow],
        ),
      ),
      child: Container(
        padding: EdgeInsets.all(size * 0.04),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: _fill(),
      ),
    );
  }
}

class PostCard extends StatefulWidget {
  final Post post;
  final VoidCallback onLike;
  final VoidCallback onSave;
  final VoidCallback onOpen;
  final VoidCallback onOpenAuthor;
  final VoidCallback onMore;
  final VoidCallback? onPin;

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onSave,
    required this.onOpen,
    required this.onOpenAuthor,
    required this.onMore,
    this.onPin,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _heart = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );
  bool _expanded = false;

  @override
  void dispose() {
    _heart.dispose();
    super.dispose();
  }

  void _doubleTapLike() {
    HapticFeedback.mediumImpact();
    if (!widget.post.likedByMe) widget.onLike();
    _heart.forward(from: 0);
  }

  Widget _action({
    required Widget icon,
    String? label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            icon,
            if (label != null) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AuthColors.ink,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final author = p.author;
    final handle = author?.handle ?? 'user';
    final hasCaption = p.caption != null && p.caption!.trim().isNotEmpty;
    final tags = [
      if (p.style != null) p.style!,
      if (p.occasion != null) p.occasion!,
    ];

    return Container(
      decoration: outfitGlass(radius: 32),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 0, 10),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onOpenAuthor,
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      children: [
                        AuthorAvatar(url: author?.facePhotoUrl, size: 42, ring: true),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                handle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AuthColors.ink,
                                ),
                              ),
                              Text(
                                timeAgo(p.createdAt),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AuthColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  onPressed: widget.onMore,
                  icon: const Icon(Icons.more_horiz_rounded, color: AuthColors.ink),
                ),
              ],
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: GestureDetector(
              onTap: widget.onOpen,
              onDoubleTap: _doubleTapLike,
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: p.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: AuthColors.lilac.withValues(alpha: 0.25)),
                      errorWidget: (_, __, ___) => Container(
                        color: AuthColors.lilac.withValues(alpha: 0.25),
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: AuthColors.muted,
                        ),
                      ),
                    ),
                    if (p.style != null)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            p.style!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    Center(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _heart,
                          builder: (context, _) {
                            if (!_heart.isAnimating) return const SizedBox.shrink();
                            final t = _heart.value;
                            final scale = 0.4 +
                                0.9 *
                                    Curves.easeOutBack
                                        .transform((t / 0.45).clamp(0.0, 1.0));
                            final opacity = t < 0.65
                                ? 1.0
                                : (1 - (t - 0.65) / 0.35).clamp(0.0, 1.0);
                            return Opacity(
                              opacity: opacity,
                              child: Transform.scale(
                                scale: scale,
                                child: const Icon(
                                  Icons.favorite_rounded,
                                  size: 110,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Color(0x55000000),
                                      blurRadius: 24,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
            child: Row(
              children: [
                _action(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      p.likedByMe
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      key: ValueKey(p.likedByMe),
                      size: 27,
                      color: p.likedByMe ? AuthColors.pinkGlow : AuthColors.ink,
                    ),
                  ),
                  label: '${p.likesCount}',
                  onTap: () {
                    HapticFeedback.lightImpact();
                    widget.onLike();
                  },
                ),
                _action(
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 25,
                    color: AuthColors.ink,
                  ),
                  label: '${p.commentsCount}',
                  onTap: widget.onOpen,
                ),
                if (widget.onPin != null)
                  _action(
                    icon: const Icon(
                      Icons.push_pin_outlined,
                      size: 25,
                      color: AuthColors.ink,
                    ),
                    label: 'Save',
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onPin!();
                    },
                  ),
                const Spacer(),
                _action(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      p.savedByMe
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      key: ValueKey(p.savedByMe),
                      size: 27,
                      color: AuthColors.ink,
                    ),
                  ),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    widget.onSave();
                  },
                ),
              ],
            ),
          ),
          if (hasCaption)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
              child: GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: RichText(
                  maxLines: _expanded ? null : 2,
                  overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: AuthColors.ink,
                    ),
                    children: [
                      TextSpan(
                        text: '$handle  ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: p.caption!.trim()),
                    ],
                  ),
                ),
              ),
            ),
          if (p.commentsCount > 0)
            GestureDetector(
              onTap: widget.onOpen,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                child: Text(
                  'View all ${p.commentsCount} comment${p.commentsCount == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 12.5, color: AuthColors.muted),
                ),
              ),
            ),
          if (tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: tags
                    .map(
                      (t) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AuthColors.lilac.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '#$t',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AuthColors.ink,
                      ),
                    ),
                  ),
                )
                    .toList(),
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Compact tile for the Pinterest-style grid view.
class PostTile extends StatelessWidget {
  final Post post;
  final double aspectRatio;
  final VoidCallback onTap;
  final VoidCallback? onPin;

  const PostTile({
    super.key,
    required this.post,
    required this.aspectRatio,
    required this.onTap,
    this.onPin,
  });

  @override
  Widget build(BuildContext context) {
    final author = post.author;
    return OutfitPressable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Color(0x1F5B3FA0), blurRadius: 16, offset: Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: post.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: AuthColors.lilac.withValues(alpha: 0.25)),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 70,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0),
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                ),
                if (onPin != null)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        onPin!();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: AuthColors.ink,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [
                            BoxShadow(color: Color(0x33000000), blurRadius: 8),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.push_pin_outlined, size: 13, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'Save',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Row(
                    children: [
                      AuthorAvatar(url: author?.facePhotoUrl, size: 22),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          author?.handle ?? 'user',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Icon(Icons.favorite_rounded, size: 13, color: Colors.white),
                      const SizedBox(width: 3),
                      Text(
                        '${post.likesCount}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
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

/// "..." menu shared by the feed and the post page: save to a board, delete
/// your own post, or report someone else's. Returns true if the post was deleted.
Future<bool> showPostActions(
    BuildContext context, {
      required Post post,
      required bool isMine,
      required CommunityDataSource source,
      required String myId,
    }) async {
  final action = await showModalBottomSheet<String>(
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
            children: [
              const OutfitSheetHandle(),
              const SizedBox(height: 12),
              _SheetRow(
                icon: Icons.dashboard_customize_rounded,
                title: 'Save to board',
                onTap: () => Navigator.pop(sheetContext, 'board'),
              ),
              if (isMine)
                _SheetRow(
                  icon: Icons.delete_outline_rounded,
                  title: 'Delete post',
                  destructive: true,
                  onTap: () => Navigator.pop(sheetContext, 'delete'),
                )
              else
                _SheetRow(
                  icon: Icons.flag_outlined,
                  title: 'Report post',
                  onTap: () => Navigator.pop(sheetContext, 'report'),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  if (action == null || !context.mounted) return false;

  if (action == 'board') {
    await showSaveToBoardSheet(context, post: post, myId: myId);
    return false;
  }

  if (action == 'delete') {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Delete post?',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
        content: const Text(
          'This post will be removed for everyone.',
          style: TextStyle(color: AuthColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel', style: TextStyle(color: AuthColors.muted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AuthColors.ink,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    try {
      await source.deletePost(post);
      return true;
    } catch (e) {
      if (context.mounted) showAuthError(context, 'Could not delete: $e');
      return false;
    }
  }

  if (action == 'report') {
    final reason = await showModalBottomSheet<String>(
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
                const Text(
                  'Why are you reporting this?',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                for (final r in const [
                  'Spam',
                  'Inappropriate content',
                  'Harassment',
                  'Other',
                ])
                  _SheetRow(
                    icon: Icons.chevron_right_rounded,
                    title: r,
                    onTap: () => Navigator.pop(sheetContext, r),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (reason == null) return false;
    try {
      await source.reportPost(post.id, myId, reason);
      if (context.mounted) showAuthError(context, 'Thanks, we\'ll take a look.');
    } catch (e) {
      if (context.mounted) showAuthError(context, 'Could not report: $e');
    }
  }
  return false;
}

class _SheetRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool destructive;

  const _SheetRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AuthColors.error : AuthColors.ink;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}