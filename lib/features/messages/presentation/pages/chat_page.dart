import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';
import 'package:mm/features/community/presentation/pages/user_profile_page.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart'
    show AuthorAvatar;
import 'package:mm/features/messages/data/messages_data_source.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show GlassChoiceChip;

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

class ChatPage extends StatefulWidget {
  final String conversationId;
  final PersonResult other;

  const ChatPage({super.key, required this.conversationId, required this.other});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _client = Supabase.instance.client;
  late final _source = MessagesDataSource(client: _client);
  final _input = TextEditingController();
  StreamSubscription<List<ChatMessage>>? _sub;
  Timer? _poll;

  List<ChatMessage> _messages = []; // newest first
  bool _loading = true;
  bool _sending = false;
  bool _marking = false;

  String get _me => _client.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    ChatPresence.openConversationId = widget.conversationId;
    _input.addListener(() {
      if (mounted) setState(() {});
    });
    _sub = _source.watchMessages(widget.conversationId).listen(
      _onMessages,
      onError: (_) => _startPolling(),
    );
    // Safety net: if the realtime stream never answers, load once manually.
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _loading) _startPolling();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _poll?.cancel();
    _input.dispose();
    if (ChatPresence.openConversationId == widget.conversationId) {
      ChatPresence.openConversationId = null;
    }
    super.dispose();
  }

  void _onMessages(List<ChatMessage> list) {
    if (!mounted) return;
    setState(() {
      _messages = list;
      _loading = false;
    });
    _markReadIfNeeded();
  }

  void _startPolling() {
    if (_poll != null) return;
    _refresh();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _refresh());
  }

  Future<void> _refresh() async {
    try {
      final list = await _source.getMessages(widget.conversationId);
      _onMessages(list);
    } catch (_) {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  void _markReadIfNeeded() {
    final hasUnread = _messages.any((m) => m.senderId != _me && m.readAt == null);
    if (!hasUnread || _marking) return;
    _marking = true;
    _source
        .markRead(widget.conversationId)
        .catchError((_) {})
        .whenComplete(() => _marking = false);
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _sending) return;
    final backup = _input.text;
    if (preset == null) _input.clear();
    setState(() => _sending = true);
    try {
      await _source.send(widget.conversationId, text);
      HapticFeedback.lightImpact();
      if (_poll != null) await _refresh();
    } catch (e) {
      if (preset == null) _input.text = backup;
      if (mounted) showAuthError(context, 'Could not send the message');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    if (_sameDay(d, now)) return 'Today';
    if (_sameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return '${d.day} ${_months[d.month - 1]}${d.year == now.year ? '' : ' ${d.year}'}';
  }

  String _time(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Widget _dayChip(String label) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: outfitGlass(radius: 14),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AuthColors.muted,
          ),
        ),
      ),
    ),
  );

  Widget _bubble(ChatMessage m, {required bool mine, required bool seen}) {
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(22),
      topRight: const Radius.circular(22),
      bottomLeft: Radius.circular(mine ? 22 : 6),
      bottomRight: Radius.circular(mine ? 6 : 22),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.76),
          child: Column(
            crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: mine
                    ? BoxDecoration(
                  borderRadius: radius,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF34343D), Color(0xFF0B0B0E)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AuthColors.violetGlow.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                )
                    : BoxDecoration(
                  borderRadius: radius,
                  color: Colors.white.withValues(alpha: 0.82),
                  border: Border.all(color: Colors.white, width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x145B3FA0),
                      blurRadius: 12,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Text(
                  m.body,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    color: mine ? Colors.white : AuthColors.ink,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 3, 6, 0),
                child: Text(
                  seen ? '${_time(m.createdAt)} · Seen' : _time(m.createdAt),
                  style: const TextStyle(fontSize: 10.5, color: AuthColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessages() {
    final lastMine = _messages.indexWhere((m) => m.senderId == _me);
    return ListView.builder(
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      itemCount: _messages.length,
      itemBuilder: (context, i) {
        final m = _messages[i];
        final older = i + 1 < _messages.length ? _messages[i + 1] : null;
        final showDay = older == null || !_sameDay(older.createdAt, m.createdAt);
        final mine = m.senderId == _me;
        return Column(
          children: [
            if (showDay) _dayChip(_dayLabel(m.createdAt)),
            _bubble(m, mine: mine, seen: mine && i == lastMine && m.readAt != null),
          ],
        );
      },
    );
  }

  Widget _buildEmpty() {
    const quick = ['Hi! ✨', 'Love your looks!', 'Where is this from?'];
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AuthorAvatar(url: widget.other.avatarUrl, size: 76, ring: true),
              const SizedBox(height: 14),
              Text(
                'Say hi to ${widget.other.displayName}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AuthColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Start the conversation with a quick message.',
                textAlign: TextAlign.center,
                style: AuthText.subtitle,
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: quick
                    .map((q) => GlassChoiceChip(label: q, selected: false, onTap: () => _send(q)))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComposer() {
    final canSend = _input.text.trim().isNotEmpty && !_sending;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
        decoration: outfitGlass(radius: 30),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 5,
                maxLength: 2000,
                cursorColor: AuthColors.ink,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 15, color: AuthColors.ink),
                decoration: InputDecoration(
                  hintText: 'Message…',
                  hintStyle: TextStyle(color: AuthColors.muted.withValues(alpha: 0.7)),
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
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: GestureDetector(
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
                  child: Icon(
                    Icons.arrow_upward_rounded,
                    size: 22,
                    color: canSend ? Colors.white : AuthColors.muted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final other = widget.other;
    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                child: Row(
                  children: [
                    AuthGlassIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => UserProfilePage(userId: other.id),
                          ),
                        ),
                        child: Row(
                          children: [
                            AuthorAvatar(url: other.avatarUrl, size: 42, ring: true),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    other.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AuthColors.ink,
                                    ),
                                  ),
                                  Text(
                                    '@${other.handle}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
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
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator(color: AuthColors.ink))
                    : _messages.isEmpty
                    ? _buildEmpty()
                    : _buildMessages(),
              ),
              _buildComposer(),
            ],
          ),
        ),
      ),
    );
  }
}