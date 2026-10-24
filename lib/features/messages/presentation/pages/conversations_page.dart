import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart'
    show AuthorAvatar, timeAgo;
import 'package:mm/features/messages/data/messages_data_source.dart';
import 'package:mm/features/messages/presentation/pages/chat_page.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/profile/presentation/widgets/profile_widgets.dart'
    show GlassTextField;

class ConversationsPage extends StatefulWidget {
  const ConversationsPage({super.key});

  @override
  State<ConversationsPage> createState() => _ConversationsPageState();
}

class _ConversationsPageState extends State<ConversationsPage> {
  final _client = Supabase.instance.client;
  late final _source = MessagesDataSource(client: _client);
  StreamSubscription<List<Map<String, dynamic>>>? _sub;
  List<Conversation> _items = [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
    _sub = _source.watchConversationChanges().listen(
          (_) => _load(silent: true),
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final items = await _source.getConversations();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _failed = false;
      });
    } catch (e) {
      debugPrint('Conversations failed: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _open(Conversation c) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatPage(
          conversationId: c.id,
          other: c.other ?? PersonResult(id: c.otherId),
        ),
      ),
    );
    _load(silent: true);
  }

  Future<void> _newMessage() async {
    final person = await showModalBottomSheet<PersonResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NewMessageSheet(discover: DiscoverDataSource(client: _client)),
    );
    if (person == null || !mounted) return;
    try {
      final cid = await _source.startConversation(person.id);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChatPage(conversationId: cid, other: person)),
      );
      _load(silent: true);
    } catch (e) {
      if (mounted) showAuthError(context, 'Could not start the chat: $e');
    }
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
                child: Row(
                  children: [
                    Expanded(
                      child: OutfitPageHeader(
                        eyebrow: 'Inbox',
                        title: 'Messages',
                        onBack: () => Navigator.pop(context),
                      ),
                    ),
                    OutfitGlossyButton(icon: Icons.edit_rounded, size: 46, onTap: _newMessage),
                  ],
                ),
              ),
              Expanded(child: _buildBody()),
            ],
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
        title: 'Messages are unavailable',
        subtitle: 'Check your connection, or run the latest SQL migration.',
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    if (_items.isEmpty) {
      return OutfitEmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'No messages yet',
        subtitle: 'Say hi to someone whose looks you love.',
        actionLabel: 'New message',
        onAction: _newMessage,
      );
    }
    return RefreshIndicator(
      color: AuthColors.ink,
      backgroundColor: Colors.white,
      onRefresh: () => _load(silent: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: _items.length,
        itemBuilder: (context, i) => OutfitAppear(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ConversationTile(item: _items[i], onTap: () => _open(_items[i])),
          ),
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Conversation item;
  final VoidCallback onTap;

  const _ConversationTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final other = item.other;
    final unread = item.unread > 0;
    return OutfitPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: outfitGlass(radius: 26),
        child: Row(
          children: [
            AuthorAvatar(url: other?.avatarUrl, size: 54, ring: unread),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          other?.displayName ?? 'User',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AuthColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        timeAgo(item.lastMessageAt),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                          color: unread ? AuthColors.ink : AuthColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.lastMessage ?? 'Say hi 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
                            color: unread ? AuthColors.ink : AuthColors.muted,
                          ),
                        ),
                      ),
                      if (unread)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AuthColors.ink,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Text(
                            '${item.unread}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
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

class _NewMessageSheet extends StatefulWidget {
  final DiscoverDataSource discover;
  const _NewMessageSheet({required this.discover});

  @override
  State<_NewMessageSheet> createState() => _NewMessageSheetState();
}

class _NewMessageSheetState extends State<_NewMessageSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<PersonResult> _results = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(v.trim()));
  }

  Future<void> _search(String q) async {
    setState(() => _loading = true);
    try {
      final list = q.length < 2
          ? await widget.discover.suggestedPeople()
          : await widget.discover.searchPeople(q);
      if (!mounted || q != _controller.text.trim()) return;
      setState(() {
        _results = list;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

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
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: OutfitSheetHandle()),
              const SizedBox(height: 16),
              const Text(
                'New message',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              GlassTextField(
                hint: 'Search by name or @username',
                controller: _controller,
                prefixIcon: Icons.search_rounded,
                onChanged: _onChanged,
              ),
              const SizedBox(height: 12),
              Flexible(
                child: _loading
                    ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator(color: AuthColors.ink)),
                )
                    : _results.isEmpty
                    ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Nobody found',
                      style: TextStyle(color: AuthColors.muted),
                    ),
                  ),
                )
                    : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  itemBuilder: (context, i) {
                    final p = _results[i];
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(context, p);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            AuthorAvatar(url: p.avatarUrl, size: 46, ring: true),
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
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AuthColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AuthColors.muted,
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
    );
  }
}