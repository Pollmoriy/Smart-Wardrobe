import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';

enum NotificationType { follow, like, save, pin, comment }

class AppNotification {
  final String id;
  final NotificationType type;
  final String? actorId;
  final PersonResult? actor;
  final String? postId;
  final String? boardId;
  final String? boardName;
  final String? postImageUrl;
  final String? body;
  final DateTime createdAt;
  final bool read;

  const AppNotification({
    required this.id,
    required this.type,
    required this.createdAt,
    required this.read,
    this.actorId,
    this.actor,
    this.postId,
    this.boardId,
    this.boardName,
    this.postImageUrl,
    this.body,
  });

  String get actorHandle => actor?.handle ?? 'Someone';

  String get action {
    switch (type) {
      case NotificationType.follow:
        return 'started following you';
      case NotificationType.like:
        return 'liked your look';
      case NotificationType.save:
        return 'saved your look';
      case NotificationType.pin:
        return boardName != null
            ? 'pinned your look to $boardName'
            : 'pinned your look to a board';
      case NotificationType.comment:
        return 'commented on your look';
    }
  }

  static NotificationType _parseType(String? s) {
    for (final t in NotificationType.values) {
      if (t.name == s) return t;
    }
    return NotificationType.like;
  }

  factory AppNotification.fromRow(Map<String, dynamic> r, {PersonResult? actor}) {
    final post = r['posts'];
    final board = r['boards'];
    return AppNotification(
      id: r['id'] as String,
      type: _parseType(r['type'] as String?),
      actorId: r['actor_id'] as String?,
      actor: actor,
      postId: r['post_id'] as String?,
      boardId: r['board_id'] as String?,
      boardName: board is Map ? board['name'] as String? : null,
      postImageUrl: post is Map ? post['image_url'] as String? : null,
      body: r['body'] as String?,
      createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      read: r['read_at'] != null,
    );
  }
}

class NotificationsDataSource {
  final SupabaseClient client;
  const NotificationsDataSource({required this.client});

  String get _me => client.auth.currentUser!.id;

  Future<List<AppNotification>> getNotifications({int limit = 60}) async {
    final rows = await client
        .from('notifications')
        .select(
      'id, type, actor_id, post_id, board_id, body, created_at, read_at, '
          'posts(image_url), boards(name)',
    )
        .eq('user_id', _me)
        .order('created_at', ascending: false)
        .limit(limit);

    final list = (rows as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final actorIds = list.map((r) => r['actor_id']).whereType<String>();
    final actors = await DiscoverDataSource(client: client).profilesByIds(actorIds);

    return [
      for (final r in list)
        AppNotification.fromRow(r, actor: actors[r['actor_id']]),
    ];
  }

  Future<void> markAllRead() async {
    await client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('user_id', _me)
        .isFilter('read_at', null);
  }

  Stream<List<Map<String, dynamic>>> _raw() {
    return client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', _me)
        .order('created_at', ascending: false)
        .limit(100);
  }

  Future<int> _unreadOnce() async {
    final rows = await client
        .from('notifications')
        .select('id')
        .eq('user_id', _me)
        .isFilter('read_at', null);
    return (rows as List).length;
  }

  /// Number of unread notifications, live.
  Stream<int> watchUnreadCount() async* {
    try {
      yield await _unreadOnce();
    } catch (_) {
      yield 0;
      return;
    }
    try {
      await for (final rows in _raw()) {
        yield rows.where((r) => r['read_at'] == null).length;
      }
    } catch (_) {
      // realtime unavailable: keep the last value
    }
  }

  /// Emits each notification that arrives after the stream was opened.
  Stream<Map<String, dynamic>> watchNew() async* {
    final seen = <String>{};
    var first = true;
    try {
      await for (final rows in _raw()) {
        if (first) {
          seen.addAll(rows.map((r) => r['id'] as String));
          first = false;
          continue;
        }
        for (final r in rows) {
          final id = r['id'] as String;
          if (seen.add(id) && r['read_at'] == null) yield r;
        }
      }
    } catch (_) {
      // realtime unavailable
    }
  }
}