import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
    id: m['id'] as String,
    conversationId: m['conversation_id'] as String,
    senderId: m['sender_id'] as String,
    body: (m['body'] as String?) ?? '',
    createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
    readAt: m['read_at'] == null
        ? null
        : DateTime.parse(m['read_at'] as String).toLocal(),
  );
}

class Conversation {
  final String id;
  final String otherId;
  final PersonResult? other;
  final String? lastMessage;
  final DateTime lastMessageAt;
  final int unread;

  const Conversation({
    required this.id,
    required this.otherId,
    required this.other,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unread,
  });
}

class MessagesDataSource {
  final SupabaseClient client;
  const MessagesDataSource({required this.client});

  String get _me => client.auth.currentUser!.id;

  /// Finds or creates the conversation with [otherId]; returns its id.
  Future<String> startConversation(String otherId) async {
    final res = await client.rpc('start_conversation', params: {'other': otherId});
    return res as String;
  }

  Future<Map<String, int>> _unreadByConversation() async {
    final rows = await client
        .from('messages')
        .select('conversation_id')
        .neq('sender_id', _me)
        .isFilter('read_at', null);
    final map = <String, int>{};
    for (final r in rows as List) {
      final id = (r as Map)['conversation_id'] as String;
      map[id] = (map[id] ?? 0) + 1;
    }
    return map;
  }

  Future<List<Conversation>> getConversations() async {
    final me = _me;
    final rows = await client
        .from('conversations')
        .select()
        .order('last_message_at', ascending: false);
    final list = (rows as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    String otherOf(Map<String, dynamic> r) =>
        (r['user_a'] == me ? r['user_b'] : r['user_a']) as String;

    final profiles = await DiscoverDataSource(client: client)
        .profilesByIds(list.map(otherOf));
    final unread = await _unreadByConversation();

    return [
      for (final r in list)
        Conversation(
          id: r['id'] as String,
          otherId: otherOf(r),
          other: profiles[otherOf(r)],
          lastMessage: r['last_message'] as String?,
          lastMessageAt: DateTime.parse(r['last_message_at'] as String).toLocal(),
          unread: unread[r['id']] ?? 0,
        ),
    ];
  }

  Future<List<ChatMessage>> getMessages(String conversationId) async {
    final rows = await client
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: false)
        .limit(200);
    return (rows as List)
        .map((r) => ChatMessage.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  /// Live messages, newest first.
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: false)
        .limit(200)
        .map((rows) => rows.map(ChatMessage.fromMap).toList());
  }

  Stream<List<Map<String, dynamic>>> watchConversationChanges() {
    return client.from('conversations').stream(primaryKey: ['id']);
  }

  Future<void> send(String conversationId, String body) async {
    await client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': _me,
      'body': body,
    });
  }

  Future<void> markRead(String conversationId) async {
    await client.rpc('mark_conversation_read', params: {'cid': conversationId});
  }

  Future<int> _unreadTotal() async {
    final map = await _unreadByConversation();
    return map.values.fold<int>(0, (a, b) => a + b);
  }

  /// Total unread messages; refreshes whenever a conversation changes.
  Stream<int> watchUnreadCount() async* {
    try {
      yield await _unreadTotal();
    } catch (_) {
      yield 0;
      return;
    }
    try {
      await for (final _ in watchConversationChanges()) {
        yield await _unreadTotal();
      }
    } catch (_) {
      // realtime unavailable: keep the last value
    }
  }
}

class ChatPresence {
  static String? openConversationId;
}