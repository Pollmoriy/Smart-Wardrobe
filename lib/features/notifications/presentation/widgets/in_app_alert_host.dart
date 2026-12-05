import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';
import 'package:mm/features/community/presentation/widgets/post_card.dart'
    show AuthorAvatar;
import 'package:mm/features/messages/data/messages_data_source.dart';
import 'package:mm/features/messages/presentation/pages/chat_page.dart';
import 'package:mm/features/notifications/data/notifications_data_source.dart';
import 'package:mm/features/notifications/presentation/pages/notifications_page.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

class _Alert {
  final String title;
  final String subtitle;
  final String? avatarUrl;
  final IconData icon;
  final VoidCallback onTap;

  const _Alert({
    required this.title,
    required this.subtitle,
    required this.avatarUrl,
    required this.icon,
    required this.onTap,
  });
}

/// Wraps the main app and shows a glass banner at the top when a new
/// notification or message arrives while the app is open.
class InAppAlertHost extends StatefulWidget {
  final Widget child;
  const InAppAlertHost({super.key, required this.child});

  @override
  State<InAppAlertHost> createState() => _InAppAlertHostState();
}

class _InAppAlertHostState extends State<InAppAlertHost> {
  final _client = Supabase.instance.client;
  late final _notifs = NotificationsDataSource(client: _client);
  late final _discover = DiscoverDataSource(client: _client);

  StreamSubscription<Map<String, dynamic>>? _nSub;
  StreamSubscription<List<Map<String, dynamic>>>? _mSub;
  Timer? _hideTimer;

  _Alert? _alert;
  bool _visible = false;
  bool _enabled = true;
  bool _baselineSet = false;
  String? _lastMessageId;

  String get _me => _client.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final row = await _client
          .from('users')
          .select('notifications_enabled')
          .eq('id', _me)
          .maybeSingle();
      _enabled = (row?['notifications_enabled'] as bool?) ?? true;
    } catch (_) {}

    _nSub = _notifs.watchNew().listen(_onNotification, onError: (_) {});
    _mSub = _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(1)
        .listen(_onMessageRows, onError: (_) {});
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _nSub?.cancel();
    _mSub?.cancel();
    super.dispose();
  }

  Future<void> _onNotification(Map<String, dynamic> raw) async {
    if (!_enabled || !mounted) return;
    final actorId = raw['actor_id'] as String?;
    final actors = await _discover.profilesByIds([if (actorId != null) actorId]);
    if (!mounted) return;
    final n = AppNotification.fromRow(raw, actor: actors[actorId]);
    _show(
      _Alert(
        title: n.actorHandle,
        subtitle: n.type == NotificationType.comment &&
            (n.body ?? '').trim().isNotEmpty
            ? '${n.action}: ${n.body}'
            : n.action,
        avatarUrl: n.actor?.avatarUrl,
        icon: n.type == NotificationType.like
            ? Icons.favorite_rounded
            : n.type == NotificationType.follow
            ? Icons.person_add_alt_1_rounded
            : n.type == NotificationType.comment
            ? Icons.chat_bubble_rounded
            : Icons.push_pin_rounded,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NotificationsPage()),
        ),
      ),
    );
  }

  Future<void> _onMessageRows(List<Map<String, dynamic>> rows) async {
    if (!_baselineSet) {
      _baselineSet = true;
      _lastMessageId = rows.isEmpty ? null : rows.first['id'] as String?;
      return;
    }
    if (rows.isEmpty) return;
    final m = rows.first;
    final id = m['id'] as String?;
    if (id == null || id == _lastMessageId) return;
    _lastMessageId = id;

    final sender = m['sender_id'] as String?;
    final cid = m['conversation_id'] as String?;
    if (!_enabled || sender == null || cid == null || sender == _me) return;
    if (ChatPresence.openConversationId == cid) return;

    final people = await _discover.profilesByIds([sender]);
    if (!mounted) return;
    final person = people[sender] ?? PersonResult(id: sender);
    _show(
      _Alert(
        title: person.displayName,
        subtitle: (m['body'] as String?) ?? 'New message',
        avatarUrl: person.avatarUrl,
        icon: Icons.chat_bubble_rounded,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatPage(conversationId: cid, other: person),
          ),
        ),
      ),
    );
  }

  void _show(_Alert alert) {
    _hideTimer?.cancel();
    HapticFeedback.mediumImpact();
    setState(() {
      _alert = alert;
      _visible = true;
    });
    _hideTimer = Timer(const Duration(milliseconds: 4800), _hide);
  }

  void _hide() {
    _hideTimer?.cancel();
    if (mounted) setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    final alert = _alert;
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: IgnorePointer(
              ignoring: !_visible,
              child: AnimatedSlide(
                offset: _visible ? Offset.zero : const Offset(0, -1.8),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: _visible ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: alert == null
                        ? const SizedBox.shrink()
                        : GestureDetector(
                      onTap: () {
                        _hide();
                        alert.onTap();
                      },
                      onVerticalDragEnd: (d) {
                        if ((d.primaryVelocity ?? 0) < -100) _hide();
                      },
                      child: Material(
                        color: Colors.transparent,
                        child: GlassPanel(
                          radius: 28,
                          blur: 24,
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 48,
                                height: 48,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    AuthorAvatar(
                                      url: alert.avatarUrl,
                                      size: 46,
                                      ring: true,
                                    ),
                                    Positioned(
                                      right: -3,
                                      bottom: -3,
                                      child: Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          color: AuthColors.ink,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2,
                                          ),
                                        ),
                                        child: Icon(
                                          alert.icon,
                                          size: 11,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      alert.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: AuthColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      alert.subtitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        height: 1.3,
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
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}