import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/boards_data_source.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';
import 'package:mm/features/community/presentation/pages/post_detail_page.dart';
import 'package:mm/features/community/presentation/pages/user_profile_page.dart';
import 'package:mm/features/community/presentation/widgets/board_sheets.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart'
    show AuthorAvatar;
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

/// "Boards" block for a profile: header (+ New board for the owner) and a grid.
class BoardsSection extends StatefulWidget {
  final String ownerId;
  final bool isOwn;

  const BoardsSection({super.key, required this.ownerId, required this.isOwn});

  @override
  State<BoardsSection> createState() => _BoardsSectionState();
}

class _BoardsSectionState extends State<BoardsSection> {
  final _source = BoardsDataSource(client: Supabase.instance.client);
  List<Board> _boards = [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final boards = await _source.getBoards(
        widget.ownerId,
        includePrivate: widget.isOwn,
      );
      if (!mounted) return;
      setState(() {
        _boards = boards;
        _loading = false;
        _failed = false;
      });
    } catch (e) {
      debugPrint('Boards load failed: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _create() async {
    final created = await showBoardEditor(
      context,
      source: _source,
      userId: widget.ownerId,
    );
    if (created != null) _load();
  }

  Future<void> _open(Board b) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BoardDetailPage(board: b, isOwn: widget.isOwn),
      ),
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
                'Boards',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
            ),
            if (widget.isOwn)
              GestureDetector(
                onTap: _create,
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
                        'New board',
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
        else if (_failed)
          const _InfoPanel(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load boards',
            subtitle: 'Check your connection, or run the latest SQL migration.',
          )
        else if (_boards.isEmpty)
            _InfoPanel(
              icon: Icons.dashboard_rounded,
              title: widget.isOwn ? 'Create your first board' : 'No public boards yet',
              subtitle: widget.isOwn
                  ? 'Tap Save on any look in Community to collect it on a board.'
                  : 'Boards they share will appear here.',
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.84,
              ),
              itemCount: _boards.length,
              itemBuilder: (context, i) => OutfitAppear(
                index: i,
                child: BoardCard(board: _boards[i], onTap: () => _open(_boards[i])),
              ),
            ),
      ],
    );
  }
}

class _InfoPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoPanel({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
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
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center, style: AuthText.subtitle),
          ],
        ),
      ),
    );
  }
}

class BoardCard extends StatelessWidget {
  final Board board;
  final VoidCallback onTap;
  final bool showOwner;

  const BoardCard({
    super.key,
    required this.board,
    required this.onTap,
    this.showOwner = false,
  });

  Widget _img(String url) => CachedNetworkImage(
    imageUrl: url,
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    placeholder: (_, __) => Container(color: AuthColors.lilac.withValues(alpha: 0.25)),
  );

  Widget _mosaic() {
    final c = board.covers;
    if (c.isEmpty) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AuthColors.lilac, AuthColors.pink, AuthColors.sky],
          ),
        ),
        child: const Center(
          child: Icon(Icons.dashboard_rounded, color: Colors.white, size: 34),
        ),
      );
    }
    if (c.length == 1) return _img(c.first);
    final rest = c.skip(1).take(2).toList();
    return Row(
      children: [
        Expanded(flex: 3, child: _img(c.first)),
        const SizedBox(width: 2),
        Expanded(
          flex: 2,
          child: Column(
            children: [
              for (var i = 0; i < rest.length; i++) ...[
                if (i > 0) const SizedBox(height: 2),
                Expanded(child: _img(rest[i])),
              ],
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final owner = board.owner;
    return OutfitPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
          boxShadow: const [
            BoxShadow(color: Color(0x1A5B3FA0), blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _mosaic(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    board.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (showOwner)
                    Row(
                      children: [
                        AuthorAvatar(url: owner?.avatarUrl, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            owner?.handle ?? 'user',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AuthColors.muted),
                          ),
                        ),
                        Text(
                          '${board.pinCount}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AuthColors.ink,
                          ),
                        ),
                        const Icon(Icons.push_pin_outlined, size: 11, color: AuthColors.muted),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Icon(visibilityIcon(board.visibility), size: 12, color: AuthColors.muted),
                        const SizedBox(width: 4),
                        Text(
                          '${board.pinCount} ${board.pinCount == 1 ? 'pin' : 'pins'}',
                          style: const TextStyle(fontSize: 11.5, color: AuthColors.muted),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BoardDetailPage extends StatefulWidget {
  final Board board;
  final bool isOwn;

  const BoardDetailPage({super.key, required this.board, required this.isOwn});

  @override
  State<BoardDetailPage> createState() => _BoardDetailPageState();
}

class _BoardDetailPageState extends State<BoardDetailPage> {
  final _client = Supabase.instance.client;
  late final _source = BoardsDataSource(client: _client);
  late final _community = CommunityDataSource(client: _client);
  late Board _board = widget.board;
  PersonResult? _owner;
  List<BoardPin> _pins = [];
  bool _loading = true;
  bool _opening = false;

  static const _ratios = [0.8, 0.68, 0.92, 0.74];

  String get _myId => _client.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _owner = widget.board.owner;
    _load();
    if (_owner == null && !widget.isOwn) _loadOwner();
  }

  Future<void> _loadOwner() async {
    final m = await DiscoverDataSource(client: _client).profilesByIds([_board.userId]);
    if (mounted) setState(() => _owner = m[_board.userId]);
  }

  Future<void> _load() async {
    try {
      final pins = await _source.getPins(_board.id);
      if (!mounted) return;
      setState(() {
        _pins = pins;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final updated = await showBoardEditor(
      context,
      source: _source,
      userId: _board.userId,
      existing: _board,
    );
    if (updated != null && mounted) setState(() => _board = updated);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Delete board?',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: AuthColors.ink,
          ),
        ),
        content: const Text(
          'The board will be removed. The looks on it stay in the community.',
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
    if (ok != true) return;
    try {
      await _source.deleteBoard(_board.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showAuthError(context, 'Could not delete: $e');
    }
  }

  Future<void> _removePin(BoardPin pin) async {
    HapticFeedback.mediumImpact();
    final index = _pins.indexOf(pin);
    setState(() => _pins.remove(pin));
    try {
      await _source.removePost(_board.id, pin.postId);
    } catch (_) {
      if (mounted) {
        setState(() => _pins.insert(index.clamp(0, _pins.length), pin));
        showAuthError(context, 'Could not remove the pin');
      }
    }
  }

  Future<void> _openPin(BoardPin pin) async {
    if (_opening) return;
    _opening = true;
    try {
      final posts = await _community.getPosts(
        myId: _myId,
        scope: FeedScope.user,
        userId: pin.userId,
      );
      final match = posts.where((p) => p.id == pin.postId).toList();
      if (!mounted) return;
      if (match.isEmpty) {
        showAuthError(context, 'This post is no longer available');
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PostDetailPage(post: match.first)),
      );
      _load();
    } catch (_) {
      if (mounted) showAuthError(context, 'Could not open this post');
    } finally {
      _opening = false;
    }
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6)],
        ),
        child: Icon(icon, size: 16, color: AuthColors.ink),
      ),
    );
  }

  Widget _pinTile(BoardPin pin, int index, double ratio) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutfitAppear(
        index: index,
        child: Stack(
          children: [
            OutfitPressable(
              onTap: () => _openPin(pin),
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
                    aspectRatio: ratio,
                    child: CachedNetworkImage(
                      imageUrl: pin.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: AuthColors.lilac.withValues(alpha: 0.25)),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: widget.isOwn
                  ? _roundButton(Icons.close_rounded, () => _removePin(pin))
                  : _roundButton(
                Icons.push_pin_outlined,
                    () => showSaveToBoardSheet(
                  context,
                  postId: pin.postId,
                  myId: _myId,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _masonry() {
    final left = <Widget>[];
    final right = <Widget>[];
    double lh = 0;
    double rh = 0;
    for (var i = 0; i < _pins.length; i++) {
      final pin = _pins[i];
      final ratio = _ratios[pin.postId.hashCode.abs() % _ratios.length];
      final tile = _pinTile(pin, i, ratio);
      if (lh <= rh) {
        left.add(tile);
        lh += 1 / ratio;
      } else {
        right.add(tile);
        rh += 1 / ratio;
      }
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: left)),
        const SizedBox(width: 12),
        Expanded(child: Column(children: right)),
      ],
    );
  }

  Widget _chip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: outfitGlass(radius: 18),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AuthColors.violetGlow),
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

  @override
  Widget build(BuildContext context) {
    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            child: AuthFadeIn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AuthGlassIconButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'BOARD',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.8,
                                color: AuthColors.muted,
                              ),
                            ),
                            Text(
                              _board.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AuthText.headline.copyWith(fontSize: 28),
                            ),
                          ],
                        ),
                      ),
                      if (widget.isOwn)
                        PopupMenuButton<String>(
                          onSelected: (v) => v == 'edit' ? _edit() : _delete(),
                          color: Colors.white,
                          elevation: 8,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit board')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Delete board',
                                style: TextStyle(color: AuthColors.error),
                              ),
                            ),
                          ],
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: outfitGlass(radius: 23),
                            child: const Icon(Icons.more_horiz_rounded, color: AuthColors.ink),
                          ),
                        ),
                    ],
                  ),
                  if (!widget.isOwn && _owner != null) ...[
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => UserProfilePage(userId: _board.userId),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AuthorAvatar(url: _owner!.avatarUrl, size: 30, ring: true),
                          const SizedBox(width: 8),
                          Text(
                            '@${_owner!.handle}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AuthColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_board.description != null && _board.description!.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      _board.description!,
                      style: const TextStyle(fontSize: 14, height: 1.45, color: AuthColors.ink),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(
                        Icons.push_pin_outlined,
                        '${_pins.length} ${_pins.length == 1 ? 'pin' : 'pins'}',
                      ),
                      if (widget.isOwn)
                        _chip(visibilityIcon(_board.visibility), visibilityLabel(_board.visibility)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator(color: AuthColors.ink)),
                    )
                  else if (_pins.isEmpty)
                    _InfoPanel(
                      icon: Icons.push_pin_outlined,
                      title: 'No pins yet',
                      subtitle: widget.isOwn
                          ? 'Tap Save on any look in Community and choose this board.'
                          : 'Nothing has been pinned here yet.',
                    )
                  else
                    _masonry(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}