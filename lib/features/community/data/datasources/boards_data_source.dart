import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';

enum BoardVisibility { private, profile, community }

class Board {
  final String id;
  final String userId;
  final String name;
  final String? description;
  final BoardVisibility visibility;
  final List<String> covers;
  final int pinCount;
  final PersonResult? owner;

  const Board({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    this.visibility = BoardVisibility.profile,
    this.covers = const [],
    this.pinCount = 0,
    this.owner,
  });

  bool get isPrivate => visibility == BoardVisibility.private;
  bool get isPublished => visibility == BoardVisibility.community;

  Board copyWith({String? name, BoardVisibility? visibility, PersonResult? owner}) {
    return Board(
      id: id,
      userId: userId,
      name: name ?? this.name,
      description: description,
      visibility: visibility ?? this.visibility,
      covers: covers,
      pinCount: pinCount,
      owner: owner ?? this.owner,
    );
  }
}

class BoardPin {
  final String postId;
  final String userId;
  final String imageUrl;

  const BoardPin({
    required this.postId,
    required this.userId,
    required this.imageUrl,
  });
}

class BoardsDataSource {
  final SupabaseClient client;
  const BoardsDataSource({required this.client});

  static const _select =
      'id, user_id, name, description, is_private, is_published, created_at, '
      'board_posts(added_at, posts(image_url))';

  static BoardVisibility _visibilityOf(Map<String, dynamic> row) {
    final priv = (row['is_private'] as bool?) ?? false;
    final pub = (row['is_published'] as bool?) ?? false;
    if (priv) return BoardVisibility.private;
    return pub ? BoardVisibility.community : BoardVisibility.profile;
  }

  static Map<String, dynamic> _visibilityFields(BoardVisibility v) => {
    'is_private': v == BoardVisibility.private,
    'is_published': v == BoardVisibility.community,
  };

  Board _parse(Map<String, dynamic> row) {
    final pins = ((row['board_posts'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList()
      ..sort((a, b) => '${b['added_at']}'.compareTo('${a['added_at']}'));

    final covers = <String>[];
    for (final p in pins) {
      final post = p['posts'];
      final url = post is Map ? post['image_url'] : null;
      if (url is String && url.isNotEmpty) covers.add(url);
      if (covers.length == 4) break;
    }

    return Board(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      name: row['name'] as String,
      description: row['description'] as String?,
      visibility: _visibilityOf(row),
      covers: covers,
      pinCount: pins.length,
    );
  }

  Future<List<Board>> _withOwners(List<Board> boards) async {
    final owners = await DiscoverDataSource(client: client)
        .profilesByIds(boards.map((b) => b.userId));
    return boards.map((b) => b.copyWith(owner: owners[b.userId])).toList();
  }

  List<Board> _parseAll(dynamic rows) => (rows as List)
      .map((r) => _parse(Map<String, dynamic>.from(r as Map)))
      .toList();

  /// Boards of one person. For other people only non-private boards come back.
  Future<List<Board>> getBoards(String ownerId, {required bool includePrivate}) async {
    var query = client.from('boards').select(_select).eq('user_id', ownerId);
    if (!includePrivate) query = query.eq('is_private', false);
    final rows = await query.order('created_at', ascending: true);
    return _parseAll(rows);
  }

  /// Boards that people published to the Community.
  Future<List<Board>> getCommunityBoards({int limit = 40}) async {
    final rows = await client
        .from('boards')
        .select(_select)
        .eq('is_private', false)
        .eq('is_published', true)
        .order('created_at', ascending: false)
        .limit(limit);
    final boards = _parseAll(rows).where((b) => b.pinCount > 0).toList();
    return _withOwners(boards);
  }

  Future<List<Board>> searchBoards(String query, {int limit = 20}) async {
    final q = query.replaceAll(RegExp(r'[%,()*\\]'), '').trim();
    if (q.isEmpty) return [];
    final rows = await client
        .from('boards')
        .select(_select)
        .eq('is_private', false)
        .eq('is_published', true)
        .ilike('name', '%$q%')
        .limit(limit);
    final boards = _parseAll(rows).where((b) => b.pinCount > 0).toList();
    return _withOwners(boards);
  }

  Future<Board> createBoard({
    required String userId,
    required String name,
    String? description,
    required BoardVisibility visibility,
  }) async {
    final row = await client
        .from('boards')
        .insert({
      'user_id': userId,
      'name': name,
      'description': description,
      ..._visibilityFields(visibility),
    })
        .select(_select)
        .single();
    return _parse(Map<String, dynamic>.from(row));
  }

  Future<void> updateBoard(
      String id, {
        required String name,
        String? description,
        required BoardVisibility visibility,
      }) async {
    await client.from('boards').update({
      'name': name,
      'description': description,
      ..._visibilityFields(visibility),
    }).eq('id', id);
  }

  Future<void> setVisibility(String id, BoardVisibility visibility) async {
    await client.from('boards').update(_visibilityFields(visibility)).eq('id', id);
  }

  Future<void> deleteBoard(String id) async {
    await client.from('boards').delete().eq('id', id);
  }

  Future<List<BoardPin>> getPins(String boardId) async {
    final rows = await client
        .from('board_posts')
        .select('post_id, added_at, posts(id, user_id, image_url)')
        .eq('board_id', boardId);

    final list = (rows as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList()
      ..sort((a, b) => '${b['added_at']}'.compareTo('${a['added_at']}'));

    final pins = <BoardPin>[];
    for (final r in list) {
      final post = r['posts'];
      if (post is! Map) continue; // hidden by RLS or deleted
      final url = post['image_url'];
      final author = post['user_id'];
      if (url is String && author is String) {
        pins.add(BoardPin(postId: r['post_id'] as String, userId: author, imageUrl: url));
      }
    }
    return pins;
  }

  Future<void> addPost(String boardId, String postId) async {
    try {
      await client.from('board_posts').insert({'board_id': boardId, 'post_id': postId});
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow; // already on this board
    }
  }

  Future<void> removePost(String boardId, String postId) async {
    await client
        .from('board_posts')
        .delete()
        .eq('board_id', boardId)
        .eq('post_id', postId);
  }

  Future<Set<String>> boardIdsContaining(String postId) async {
    final rows = await client.from('board_posts').select('board_id').eq('post_id', postId);
    return (rows as List).map((r) => (r as Map)['board_id'] as String).toSet();
  }
}