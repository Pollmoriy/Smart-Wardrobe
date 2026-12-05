import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';
import 'package:mm/features/community/presentation/pages/user_profile_page.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/community/presentation/widgets/board_sheets.dart';

class PostDetailPage extends StatefulWidget {
  final Post post;

  const PostDetailPage({super.key, required this.post});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final _source = CommunityDataSource(client: Supabase.instance.client);
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String get _myId => Supabase.instance.client.auth.currentUser!.id;

  late Post _post;
  List<PostComment> _comments = [];
  bool _loadingComments = true;
  bool _sending = false;

  bool get _isMine => _post.userId == _myId;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
    _loadComments();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    showAuthError(context, message);
  }

  Future<void> _loadComments() async {
    try {
      final comments = await _source.getComments(_post.id);
      if (!mounted) return;
      setState(() {
        _comments = comments;
        _loadingComments = false;
        _post = _post.copyWith(commentsCount: comments.length);
      });
    } catch (_) {
      if (mounted) setState(() => _loadingComments = false);
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _source.addComment(_post.id, _myId, text);
      HapticFeedback.lightImpact();
      _controller.clear();
      await _loadComments();
    } catch (e) {
      _toast('Could not post comment');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteComment(PostComment c) async {
    try {
      await _source.deleteComment(c.id);
      await _loadComments();
    } catch (_) {
      _toast('Could not delete comment');
    }
  }

  Future<void> _toggleLike() async {
    final p = _post;
    final liked = !p.likedByMe;
    setState(
          () => _post = p.copyWith(
        likedByMe: liked,
        likesCount: p.likesCount + (liked ? 1 : -1),
      ),
    );
    try {
      await _source.setLiked(p.id, _myId, liked);
    } catch (_) {
      if (mounted) setState(() => _post = p);
      _toast('Could not update like');
    }
  }

  Future<void> _toggleSave() async {
    final p = _post;
    setState(() => _post = p.copyWith(savedByMe: !p.savedByMe));
    try {
      await _source.setSaved(p.id, _myId, !p.savedByMe);
    } catch (_) {
      if (mounted) setState(() => _post = p);
      _toast('Could not update bookmark');
    }
  }

  void _openAuthor(String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfilePage(userId: userId)),
    );
  }

  Future<void> _more() async {
    final deleted = await showPostActions(
      context,
      post: _post,
      isMine: _isMine,
      source: _source,
      myId: _myId,
    );
    if (deleted && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _controller.text.trim().isNotEmpty && !_sending;

    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: OutfitPageHeader(
                  eyebrow: 'Community',
                  title: 'Post',
                  onBack: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    PostCard(
                      post: _post,
                      onLike: _toggleLike,
                      onSave: _toggleSave,
                      onOpen: () => _focus.requestFocus(),
                      onOpenAuthor: () => _openAuthor(_post.userId),
                      onMore: _more,
                      onPin: () => showSaveToBoardSheet(
                        context,
                        post: _post,
                        myId: _myId,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _comments.isEmpty ? 'Comments' : 'Comments · ${_comments.length}',
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: AuthColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_loadingComments)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(color: AuthColors.ink),
                        ),
                      )
                    else if (_comments.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: outfitGlass(radius: 22),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 20,
                              color: AuthColors.violetGlow,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No comments yet. Say something nice ✨',
                                style: TextStyle(fontSize: 13.5, color: AuthColors.muted),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (var i = 0; i < _comments.length; i++)
                        _commentTile(_comments[i], i),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
                  decoration: outfitGlass(radius: 30),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          maxLength: 500,
                          minLines: 1,
                          maxLines: 3,
                          cursorColor: AuthColors.ink,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          style: const TextStyle(fontSize: 15, color: AuthColors.ink),
                          decoration: InputDecoration(
                            hintText: 'Add a comment…',
                            hintStyle: TextStyle(
                              color: AuthColors.muted.withValues(alpha: 0.7),
                            ),
                            counterText: '',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: canSend ? _send : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: canSend
                                ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
                            )
                                : null,
                            color: canSend ? null : AuthColors.ink.withValues(alpha: 0.08),
                            boxShadow: canSend
                                ? [
                              BoxShadow(
                                color: AuthColors.violetGlow.withValues(alpha: 0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ]
                                : null,
                          ),
                          child: _sending
                              ? const Padding(
                            padding: EdgeInsets.all(13),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : Icon(
                            Icons.arrow_upward_rounded,
                            size: 22,
                            color: canSend ? Colors.white : AuthColors.muted,
                          ),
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
    );
  }

  Widget _commentTile(PostComment c, int index) {
    final canDelete = c.userId == _myId || _isMine;
    return OutfitAppear(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => _openAuthor(c.userId),
              child: AuthorAvatar(url: c.author?.facePhotoUrl, size: 36, ring: true),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
                decoration: outfitGlass(radius: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            c.author?.handle ?? 'user',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AuthColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeAgo(c.createdAt),
                          style: const TextStyle(fontSize: 11, color: AuthColors.muted),
                        ),
                        const Spacer(),
                        if (canDelete)
                          GestureDetector(
                            onTap: () => _deleteComment(c),
                            behavior: HitTestBehavior.opaque,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AuthColors.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        c.body,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: AuthColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}