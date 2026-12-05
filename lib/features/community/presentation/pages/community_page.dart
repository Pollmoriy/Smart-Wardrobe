import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/boards_data_source.dart';
import 'package:mm/features/community/data/datasources/community_data_source.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';
import 'package:mm/features/community/presentation/pages/create_post_page.dart';
import 'package:mm/features/community/presentation/pages/post_detail_page.dart';
import 'package:mm/features/community/presentation/pages/user_profile_page.dart';
import 'package:mm/features/community/presentation/widgets/board_sheets.dart';
import 'package:mm/features/community/presentation/widgets/boards_ui.dart';
import 'package:mm/features/community/presentation/widgets/community_ui.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart';
import 'package:mm/features/messages/data/messages_data_source.dart';
import 'package:mm/features/messages/presentation/pages/conversations_page.dart';
import 'package:mm/features/outfits/presentation/pages/ai_outfit_page.dart'
    show kOutfitOccasions, kOutfitStyles;
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/profile/presentation/widgets/profile_widgets.dart'
    show GlassOptionTile;
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show GlassChoiceChip;
import 'package:mm/features/community/data/recommendation_service.dart';
import 'package:mm/features/notifications/data/notifications_data_source.dart';
import 'package:mm/features/notifications/presentation/pages/notifications_page.dart';

enum _Sort { newest, popular }

const _ratios = [0.8, 0.68, 0.92, 0.74];

class _Creator {
  final String userId;
  final AuthorProfile? author;
  int score = 0;
  _Creator(this.userId, this.author);
}

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  final _client = Supabase.instance.client;
  late final _source = CommunityDataSource(client: _client);
  late final _boardsSource = BoardsDataSource(client: _client);
  late final _discover = DiscoverDataSource(client: _client);
  late final _messages = MessagesDataSource(client: _client);
  late final _notifs = NotificationsDataSource(client: _client);
  late final Stream<int> _notifUnread = _notifs.watchUnreadCount();
  late final _reco = RecommendationService(client: _client);
  RecoProfile? _profile;
  bool _forYou = true;
  late final Stream<int> _unread = _messages.watchUnreadCount();
  final _searchController = TextEditingController();
  Timer? _debounce;

  String get _myId => _client.auth.currentUser!.id;

  int _tab = 0; // 0 Explore, 1 Following, 2 Boards
  String _query = '';
  bool _cards = false; // false = Pinterest masonry, true = big cards
  final Set<String> _styles = {};
  final Set<String> _occasions = {};
  _Sort _sort = _Sort.newest;

  List<Post> _posts = [];
  bool _loading = true;
  String? _error;

  List<Board> _boards = [];
  bool _boardsLoading = true;
  bool _boardsFailed = false;

  List<PersonResult> _people = [];
  List<Board> _boardHits = [];
  bool _searchBusy = false;

  FeedScope get _scope => _tab == 1 ? FeedScope.following : FeedScope.forYou;

  int get _filterCount =>
      _styles.length + _occasions.length + (_sort != _Sort.newest ? 1 : 0);

  @override
  void initState() {
    super.initState();
    _load();
    _loadBoards();
    _loadProfile();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ───────── data ─────────

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final posts = await _source.getPosts(myId: _myId, scope: _scope);
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _loadBoards({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _boardsLoading = true;
        _boardsFailed = false;
      });
    }
    try {
      final boards = await _boardsSource.getCommunityBoards();
      if (!mounted) return;
      setState(() {
        _boards = boards;
        _boardsLoading = false;
      });
    } catch (e) {
      debugPrint('Community boards failed: $e');
      if (!mounted) return;
      setState(() {
        _boardsLoading = false;
        _boardsFailed = true;
      });
    }
  }

  Future<void> _loadProfile() async {
    final p = await _reco.loadProfile(_myId);
    if (mounted) setState(() => _profile = p);
  }

  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsPage()),
    );
  }

  void _onQueryChanged(String v) {
    setState(() => _query = v.trim());
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _runSearch);
  }

  void _setQuery(String v) {
    _searchController.text = v;
    _searchController.selection = TextSelection.collapsed(offset: v.length);
    _onQueryChanged(v);
  }

  Future<void> _runSearch() async {
    final q = _query;
    if (q.length < 2 || _tab == 2) {
      if (mounted) {
        setState(() {
          _people = [];
          _boardHits = [];
          _searchBusy = false;
        });
      }
      return;
    }
    setState(() => _searchBusy = true);
    try {
      final r = await Future.wait<dynamic>([
        _discover.searchPeople(q),
        _boardsSource.searchBoards(q),
      ]);
      if (!mounted || q != _query) return;
      setState(() {
        _people = r[0] as List<PersonResult>;
        _boardHits = r[1] as List<Board>;
        _searchBusy = false;
      });
    } catch (e) {
      debugPrint('Search failed: $e');
      if (mounted && q == _query) setState(() => _searchBusy = false);
    }
  }

  // ───────── post actions ─────────

  void _replace(Post updated) {
    setState(() {
      final i = _posts.indexWhere((p) => p.id == updated.id);
      if (i != -1) _posts[i] = updated;
    });
  }

  void _toast(String message) {
    if (mounted) showAuthError(context, message);
  }

  Future<void> _toggleLike(Post p) async {
    final liked = !p.likedByMe;
    _replace(
      p.copyWith(likedByMe: liked, likesCount: p.likesCount + (liked ? 1 : -1)),
    );
    try {
      await _source.setLiked(p.id, _myId, liked);
    } catch (_) {
      _replace(p);
      _toast('Could not update like');
    }
  }

  Future<void> _toggleSave(Post p) async {
    final saved = !p.savedByMe;
    _replace(p.copyWith(savedByMe: saved));
    try {
      await _source.setSaved(p.id, _myId, saved);
    } catch (_) {
      _replace(p);
      _toast('Could not update bookmark');
    }
  }

  Future<void> _openPost(Post p) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PostDetailPage(post: p)),
    );
    _load(silent: true);
  }

  Future<void> _openProfile(String userId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserProfilePage(userId: userId)),
    );
    _load(silent: true);
  }

  Future<void> _openBoard(Board b) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BoardDetailPage(board: b, isOwn: b.userId == _myId),
      ),
    );
    _loadBoards(silent: true);
  }

  Future<void> _more(Post p) async {
    final deleted = await showPostActions(
      context,
      post: p,
      isMine: p.userId == _myId,
      source: _source,
      myId: _myId,
    );
    if (deleted) setState(() => _posts.removeWhere((x) => x.id == p.id));
  }

  void _pin(Post p) => showSaveToBoardSheet(context, post: p, myId: _myId);

  Future<void> _openInbox() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ConversationsPage()),
    );
  }

  Future<void> _openCreatePost() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreatePostPage()),
    );
    if (created == true) _load(silent: true);
  }

  Future<void> _publishBoard() async {
    await showPublishBoardsSheet(context, myId: _myId);
    _loadBoards(silent: true);
  }

  Future<void> _newBoard() async {
    final created = await showBoardEditor(
      context,
      source: _boardsSource,
      userId: _myId,
      defaultVisibility: BoardVisibility.community,
    );
    if (created != null) _loadBoards(silent: true);
  }

  void _openCreateSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Padding(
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
                const SizedBox(height: 16),
                const Text(
                  'Create',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                GlassOptionTile(
                  icon: Icons.add_photo_alternate_rounded,
                  title: 'New post',
                  subtitle: 'Share a try-on or an outfit collage',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _openCreatePost();
                  },
                ),
                const SizedBox(height: 10),
                GlassOptionTile(
                  icon: Icons.public_rounded,
                  title: 'Publish a board',
                  subtitle: 'Show one of your boards in Community',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _publishBoard();
                  },
                ),
                const SizedBox(height: 10),
                GlassOptionTile(
                  icon: Icons.dashboard_customize_rounded,
                  title: 'New board',
                  subtitle: 'Start a collection of looks you love',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _newBoard();
                  },
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────── derived data ─────────

  List<Post> get _visiblePosts {
    var list = _posts.where((p) {
      if (_styles.isNotEmpty && !_styles.contains(p.style)) return false;
      if (_occasions.isNotEmpty && !_occasions.contains(p.occasion)) return false;
      if (_query.isNotEmpty) {
        final hay =
        '${p.author?.handle ?? ''} ${p.author?.name ?? ''} ${p.caption ?? ''} ${p.style ?? ''} ${p.occasion ?? ''}'
            .toLowerCase();
        if (!hay.contains(_query.toLowerCase())) return false;
      }
      return true;
    }).toList();
    if (_sort == _Sort.popular) {
      list.sort((a, b) => b.likesCount.compareTo(a.likesCount));
    } else if (_tab == 0 && _forYou && _profile != null && _query.isEmpty) {
      list = _reco.rank(list, _profile!, myId: _myId);
    }
    return list;
  }

  List<String> get _trending {
    final counts = <String, int>{};
    for (final p in _posts) {
      for (final t in [p.style, p.occasion]) {
        if (t != null && t.trim().isNotEmpty) counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    final list = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return list.take(8).map((e) => e.key).toList();
  }

  List<_Creator> get _creators {
    final map = <String, _Creator>{};
    for (final p in _posts) {
      final c = map.putIfAbsent(p.userId, () => _Creator(p.userId, p.author));
      c.score += p.likesCount + p.commentsCount + 1;
    }
    final list = map.values.toList()..sort((a, b) => b.score.compareTo(a.score));
    return list.take(12).toList();
  }

  List<Board> get _visibleBoards {
    if (_query.isEmpty) return _boards;
    final q = _query.toLowerCase();
    return _boards
        .where((b) => '${b.name} ${b.owner?.handle ?? ''}'.toLowerCase().contains(q))
        .toList();
  }

  // ───────── filter sheet ─────────

  void _openFilterSheet() {
    final styles = {..._styles};
    final occasions = {..._occasions};
    var sort = _sort;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => Padding(
          padding: const EdgeInsets.all(12),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.86,
            ),
            child: GlassPanel(
              radius: 30,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(child: OutfitSheetHandle()),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Filters',
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 26,
                                fontWeight: FontWeight.w600,
                                color: AuthColors.ink,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setSheet(() {
                              styles.clear();
                              occasions.clear();
                              sort = _Sort.newest;
                            }),
                            child: const Text(
                              'Reset',
                              style: TextStyle(
                                color: AuthColors.muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const OutfitSectionLabel('Style (pick any)'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kOutfitStyles
                            .map(
                              (s) => GlassChoiceChip(
                            label: s,
                            selected: styles.contains(s),
                            onTap: () => setSheet(
                                  () => styles.contains(s) ? styles.remove(s) : styles.add(s),
                            ),
                          ),
                        )
                            .toList(),
                      ),
                      const SizedBox(height: 20),
                      const OutfitSectionLabel('Occasion (pick any)'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kOutfitOccasions
                            .map(
                              (o) => GlassChoiceChip(
                            label: o,
                            selected: occasions.contains(o),
                            onTap: () => setSheet(
                                  () => occasions.contains(o)
                                  ? occasions.remove(o)
                                  : occasions.add(o),
                            ),
                          ),
                        )
                            .toList(),
                      ),
                      const SizedBox(height: 20),
                      const OutfitSectionLabel('Sort by'),
                      Wrap(
                        spacing: 8,
                        children: [
                          GlassChoiceChip(
                            label: 'Newest',
                            icon: Icons.schedule_rounded,
                            selected: sort == _Sort.newest,
                            onTap: () => setSheet(() => sort = _Sort.newest),
                          ),
                          GlassChoiceChip(
                            label: 'Popular',
                            icon: Icons.local_fire_department_rounded,
                            selected: sort == _Sort.popular,
                            onTap: () => setSheet(() => sort = _Sort.popular),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      AuthPrimaryButton(
                        label: 'Apply',
                        loading: false,
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          setState(() {
                            _styles
                              ..clear()
                              ..addAll(styles);
                            _occasions
                              ..clear()
                              ..addAll(occasions);
                            _sort = sort;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _clearFilters() => setState(() {
    _styles.clear();
    _occasions.clear();
    _sort = _Sort.newest;
  });

  // ───────── UI ─────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchRow(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
              child: GlassSegmented(
                labels: const ['Explore', 'Following', 'Boards'],
                icons: const [
                  Icons.explore_rounded,
                  Icons.people_alt_rounded,
                  Icons.dashboard_rounded,
                ],
                index: _tab,
                onChanged: (i) {
                  setState(() => _tab = i);
                  if (i == 2) {
                    _loadBoards(silent: true);
                  } else {
                    _load();
                    _runSearch();
                  }
                },
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DISCOVER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.8,
                    color: AuthColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text('Community', style: AuthText.headline.copyWith(fontSize: 30)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                StreamBuilder<int>(
                  stream: _notifUnread,
                  initialData: 0,
                  builder: (context, snap) => _SquareButton(
                    icon: Icons.notifications_none_rounded,
                    badge: snap.data ?? 0,
                    onTap: _openNotifications,
                  ),
                ),
                const SizedBox(width: 8),
                StreamBuilder<int>(
                  stream: _unread,
                  initialData: 0,
                  builder: (context, snap) => _SquareButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    badge: snap.data ?? 0,
                    onTap: _openInbox,
                  ),
                ),
                const SizedBox(width: 8),
                OutfitGlossyButton(
                  icon: Icons.add_rounded,
                  size: 46,
                  onTap: _openCreateSheet,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchRow() {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: c, width: w),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: TextField(
                controller: _searchController,
                onChanged: _onQueryChanged,
                cursorColor: AuthColors.ink,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 15, color: AuthColors.ink),
                decoration: InputDecoration(
                  hintText: _tab == 2
                      ? 'Search boards'
                      : 'Search looks, people, boards',
                  hintStyle: TextStyle(color: AuthColors.muted.withValues(alpha: 0.7)),
                  prefixIcon: const Icon(Icons.search_rounded, color: AuthColors.muted),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: AuthColors.muted),
                    onPressed: () => _setQuery(''),
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.72),
                  contentPadding: EdgeInsets.zero,
                  border: border(Colors.white),
                  enabledBorder: border(Colors.white.withValues(alpha: 0.95)),
                  focusedBorder: border(AuthColors.ink, 1.3),
                ),
              ),
            ),
          ),
          if (_tab != 2) ...[
            const SizedBox(width: 10),
            _SquareButton(
              icon: Icons.tune_rounded,
              badge: _filterCount,
              onTap: _openFilterSheet,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_tab == 2) return _buildBoardsTab();
    if (_loading) return const OutfitSkeleton();
    if (_error != null) {
      return OutfitEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Couldn\'t load the feed',
        subtitle: 'Check your connection and try again.',
        actionLabel: 'Try again',
        onAction: () => _load(),
      );
    }
    if (_query.length >= 2) return _buildSearchResults();
    return _buildFeed();
  }

  // Explore / Following
  Widget _buildFeed() {
    final posts = _visiblePosts;
    final trending = _tab == 0 ? _trending : <String>[];
    final creators = _tab == 0 ? _creators : <_Creator>[];

    return RefreshIndicator(
      color: AuthColors.ink,
      backgroundColor: Colors.white,
      onRefresh: () => _load(silent: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          if (creators.isNotEmpty) SliverToBoxAdapter(child: _buildCreators(creators)),
          if (trending.isNotEmpty) SliverToBoxAdapter(child: _buildTrending(trending)),
          SliverToBoxAdapter(child: _buildToolbar(posts.length)),
          if (_filterCount > 0) SliverToBoxAdapter(child: _buildActiveFilters()),
          if (posts.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: _emptyFeed())
          else if (!_cards)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: _masonry(posts),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final p = posts[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: OutfitAppear(
                        index: index,
                        child: PostCard(
                          post: p,
                          onLike: () => _toggleLike(p),
                          onSave: () => _toggleSave(p),
                          onOpen: () => _openPost(p),
                          onOpenAuthor: () => _openProfile(p.userId),
                          onMore: () => _more(p),
                          onPin: () => _pin(p),
                        ),
                      ),
                    );
                  },
                  childCount: posts.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildToolbar(int count) {
    final styles = _profile?.styles.toList() ?? <String>[];
    final showHint = _tab == 0 && _forYou && styles.isNotEmpty && _query.isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_tab == 0) ...[
                GlassChoiceChip(
                  label: 'For you',
                  icon: Icons.auto_awesome_rounded,
                  selected: _forYou,
                  onTap: () => setState(() => _forYou = true),
                ),
                const SizedBox(width: 8),
                GlassChoiceChip(
                  label: 'Latest',
                  icon: Icons.schedule_rounded,
                  selected: !_forYou,
                  onTap: () => setState(() => _forYou = false),
                ),
              ] else
                Text(
                  '$count ${count == 1 ? 'look' : 'looks'}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.muted,
                  ),
                ),
              const Spacer(),
              _ViewToggle(cards: _cards, onChanged: (v) => setState(() => _cards = v)),
            ],
          ),
          if (showHint)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 2),
              child: Text(
                'Tuned to your styles: ${styles.take(3).join(', ')}'
                    '${styles.length > 3 ? ' +${styles.length - 3}' : ''}',
                style: const TextStyle(fontSize: 12, color: AuthColors.muted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActiveFilters() {
    final chips = <Widget>[
      for (final s in _styles) _RemovableChip(label: s, onRemove: () => setState(() => _styles.remove(s))),
      for (final o in _occasions) _RemovableChip(label: o, onRemove: () => setState(() => _occasions.remove(o))),
      if (_sort != _Sort.newest)
        _RemovableChip(label: 'Popular', onRemove: () => setState(() => _sort = _Sort.newest)),
    ];
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
        children: [
          ...chips,
          Center(
            child: GestureDetector(
              onTap: _clearFilters,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'Clear all',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AuthColors.ink,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrending(List<String> tags) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
        itemCount: tags.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          if (i == 0) {
            return const Center(
              child: Row(
                children: [
                  Icon(Icons.local_fire_department_rounded, size: 18, color: AuthColors.pinkGlow),
                  SizedBox(width: 4),
                  Text(
                    'Trending',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                ],
              ),
            );
          }
          final t = tags[i - 1];
          return GlassChoiceChip(
            label: t,
            selected: _query.toLowerCase() == t.toLowerCase(),
            onTap: () => _setQuery(_query.toLowerCase() == t.toLowerCase() ? '' : t),
          );
        },
      ),
    );
  }

  Widget _buildCreators(List<_Creator> creators) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: SizedBox(
        height: 98,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: creators.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            final c = creators[index];
            return GestureDetector(
              onTap: () => _openProfile(c.userId),
              child: SizedBox(
                width: 68,
                child: Column(
                  children: [
                    AuthorAvatar(url: c.author?.facePhotoUrl, size: 64, ring: true),
                    const SizedBox(height: 6),
                    Text(
                      c.author?.handle ?? 'user',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AuthColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _masonry(List<Post> posts) {
    final left = <Widget>[];
    final right = <Widget>[];
    double lh = 0;
    double rh = 0;
    final personalized = _tab == 0 && _forYou && _profile != null;
    for (var i = 0; i < posts.length; i++) {
      final p = posts[i];
      final ratio = _ratios[p.id.hashCode.abs() % _ratios.length];
      final reason = personalized ? _reco.reasonFor(p, _profile!, myId: _myId) : null;
      final tile = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: OutfitAppear(
          index: i,
          child: Stack(
            children: [
              PostTile(
                post: p,
                aspectRatio: ratio,
                onTap: () => _openPost(p),
                onPin: () => _pin(p),
              ),
              if (reason != null)
                Positioned(left: 10, top: 10, child: _ReasonBadge(reason)),
            ],
          ),
        ),
      );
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

  Widget _emptyFeed() {
    if (_filterCount > 0 || _query.isNotEmpty) {
      return OutfitEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No looks match',
        subtitle: 'Try other words or loosen the filters.',
        actionLabel: 'Clear filters',
        onAction: () {
          _clearFilters();
          _setQuery('');
        },
      );
    }
    if (_tab == 1) {
      return OutfitEmptyState(
        icon: Icons.people_alt_rounded,
        title: 'Nobody here yet',
        subtitle: 'Follow people to see their looks in this feed.',
        actionLabel: 'Discover looks',
        onAction: () {
          setState(() => _tab = 0);
          _load();
        },
      );
    }
    return OutfitEmptyState(
      icon: Icons.auto_awesome_rounded,
      title: 'No looks yet',
      subtitle: 'Be the first to share one.',
      actionLabel: 'Share a look',
      onAction: _openCreatePost,
    );
  }

  // Search results (people + boards + looks)
  Widget _buildSearchResults() {
    final posts = _visiblePosts;
    final nothing = _people.isEmpty && _boardHits.isEmpty && posts.isEmpty;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (_searchBusy)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: LinearProgressIndicator(
                minHeight: 2,
                color: AuthColors.ink,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
        if (_people.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 0, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OutfitSectionLabel('People'),
                  SizedBox(
                    height: 98,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(right: 20),
                      itemCount: _people.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (context, i) {
                        final p = _people[i];
                        return GestureDetector(
                          onTap: () => _openProfile(p.id),
                          child: SizedBox(
                            width: 68,
                            child: Column(
                              children: [
                                AuthorAvatar(url: p.avatarUrl, size: 64, ring: true),
                                const SizedBox(height: 6),
                                Text(
                                  p.handle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AuthColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_boardHits.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 0, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OutfitSectionLabel('Boards'),
                  SizedBox(
                    height: 210,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(right: 20),
                      itemCount: _boardHits.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => SizedBox(
                        width: 160,
                        child: BoardCard(
                          board: _boardHits[i],
                          showOwner: true,
                          onTap: () => _openBoard(_boardHits[i]),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (posts.isNotEmpty) ...[
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: OutfitSectionLabel('Looks'),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: _masonry(posts),
            ),
          ),
        ],
        if (nothing && !_searchBusy)
          SliverFillRemaining(
            hasScrollBody: false,
            child: OutfitEmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matches',
              subtitle: 'Nothing found for "$_query".',
              actionLabel: 'Clear search',
              onAction: () => _setQuery(''),
            ),
          ),
      ],
    );
  }

  // Boards tab: boards published by everyone
  Widget _buildBoardsTab() {
    if (_boardsLoading) return const OutfitSkeleton();
    if (_boardsFailed) {
      return OutfitEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Couldn\'t load boards',
        subtitle: 'Check your connection, or run the latest SQL migration.',
        actionLabel: 'Try again',
        onAction: _loadBoards,
      );
    }
    final boards = _visibleBoards;
    if (boards.isEmpty) {
      return OutfitEmptyState(
        icon: Icons.dashboard_rounded,
        title: _query.isEmpty ? 'No boards yet' : 'No boards found',
        subtitle: _query.isEmpty
            ? 'Be the first: collect looks on a board and publish it here.'
            : 'Nothing matches "$_query".',
        actionLabel: _query.isEmpty ? 'Publish a board' : 'Clear search',
        onAction: _query.isEmpty ? _publishBoard : () => _setQuery(''),
      );
    }
    return RefreshIndicator(
      color: AuthColors.ink,
      backgroundColor: Colors.white,
      onRefresh: () => _loadBoards(silent: true),
      child: GridView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.8,
        ),
        itemCount: boards.length,
        itemBuilder: (context, i) => OutfitAppear(
          index: i,
          child: BoardCard(
            board: boards[i],
            showOwner: true,
            onTap: () => _openBoard(boards[i]),
          ),
        ),
      ),
    );
  }
}

class _SquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final int badge;

  const _SquareButton({required this.icon, required this.onTap, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: outfitGlass(radius: 18),
              child: Center(child: Icon(icon, size: 22, color: AuthColors.ink)),
            ),
            if (badge > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AuthColors.pinkGlow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Text(
                    badge > 99 ? '99+' : '$badge',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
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

class _ViewToggle extends StatelessWidget {
  final bool cards;
  final ValueChanged<bool> onChanged;

  const _ViewToggle({required this.cards, required this.onChanged});

  Widget _btn(IconData icon, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 38,
        height: 34,
        decoration: BoxDecoration(
          color: selected ? AuthColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, size: 18, color: selected ? Colors.white : AuthColors.ink),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: outfitGlass(radius: 17),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.dashboard_rounded, !cards, () => onChanged(false)),
          _btn(Icons.view_agenda_rounded, cards, () => onChanged(true)),
        ],
      ),
    );
  }
}

class _RemovableChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _RemovableChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onRemove,
        child: Container(
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: outfitGlass(radius: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.close_rounded, size: 14, color: AuthColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReasonBadge extends StatelessWidget {
  final String label;
  const _ReasonBadge(this.label);

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 92),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome_rounded, size: 11, color: AuthColors.violetGlow),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AuthColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}