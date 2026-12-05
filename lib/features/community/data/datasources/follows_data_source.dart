import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/community/data/datasources/discover_data_source.dart';

/// Lists of followers / following.
/// The column names of the `follows` table are detected once and cached,
/// so this works with the existing table without extra setup.
class FollowsDataSource {
  final SupabaseClient client;
  const FollowsDataSource({required this.client});

  static String? _followerCol;
  static String? _followedCol;

  static const _followerCandidates = ['follower_id', 'user_id', 'follower'];
  static const _followedCandidates = [
    'following_id',
    'followee_id',
    'followed_id',
    'target_id',
    'followed_user_id',
    'following',
  ];

  Future<String?> _probe(List<String> candidates) async {
    for (final c in candidates) {
      try {
        await client.from('follows').select(c).limit(1);
        return c;
      } catch (_) {
        // column does not exist, try the next name
      }
    }
    return null;
  }

  Future<void> _ensureColumns() async {
    _followerCol ??= await _probe(_followerCandidates);
    _followedCol ??= await _probe(_followedCandidates);
    if (_followerCol == null || _followedCol == null) {
      throw Exception('Could not find the columns of the "follows" table');
    }
  }

  Future<List<PersonResult>> getFollowers(String userId) =>
      _list(userId, followers: true);

  Future<List<PersonResult>> getFollowing(String userId) =>
      _list(userId, followers: false);

  Future<List<PersonResult>> _list(String userId, {required bool followers}) async {
    await _ensureColumns();
    final filterCol = followers ? _followedCol! : _followerCol!;
    final pickCol = followers ? _followerCol! : _followedCol!;

    final rows = await client
        .from('follows')
        .select(pickCol)
        .eq(filterCol, userId)
        .limit(200);

    final ids = (rows as List)
        .map((r) => (r as Map)[pickCol])
        .whereType<String>()
        .toList();

    final profiles = await DiscoverDataSource(client: client).profilesByIds(ids);
    return [
      for (final id in ids)
        if (profiles[id] != null) profiles[id]!,
    ];
  }

  /// Which of [ids] am I following?
  Future<Set<String>> followedAmong(List<String> ids) async {
    if (ids.isEmpty) return {};
    await _ensureColumns();
    final me = client.auth.currentUser!.id;
    final rows = await client
        .from('follows')
        .select(_followedCol!)
        .eq(_followerCol!, me)
        .inFilter(_followedCol!, ids);
    return (rows as List)
        .map((r) => (r as Map)[_followedCol!])
        .whereType<String>()
        .toSet();
  }
}