import 'package:supabase_flutter/supabase_flutter.dart';

/// A person shown in search results, chat headers and board owners.
class PersonResult {
  final String id;
  final String? name;
  final String? username;
  final String? avatarUrl;
  final bool isPrivate;

  const PersonResult({
    required this.id,
    this.name,
    this.username,
    this.avatarUrl,
    this.isPrivate = false,
  });

  String get handle => username ?? name ?? 'user';
  String get displayName => name ?? username ?? 'User';

  factory PersonResult.fromMap(Map<String, dynamic> m) {
    String? s(dynamic v) =>
        (v is String && v.trim().isNotEmpty) ? v.trim() : null;
    final priv = m['private_account'] ?? m['is_private'] ?? false;
    return PersonResult(
      id: m['id'] as String,
      name: s(m['name']),
      username: s(m['username']),
      avatarUrl: s(m['face_photo_url']),
      isPrivate: priv == true,
    );
  }
}

class DiscoverDataSource {
  final SupabaseClient client;
  const DiscoverDataSource({required this.client});

  static String _safe(String q) => q.replaceAll(RegExp(r'[%,()*\\]'), '').trim();

  Future<List<PersonResult>> searchPeople(String query, {int limit = 20}) async {
    final q = _safe(query);
    if (q.isEmpty) return [];
    final me = client.auth.currentUser?.id;
    var req = client.from('public_profiles').select();
    if (me != null) req = req.neq('id', me);
    final rows = await req
        .or('username.ilike.%$q%,name.ilike.%$q%')
        .limit(limit);
    return (rows as List)
        .map((r) => PersonResult.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<List<PersonResult>> suggestedPeople({int limit = 20}) async {
    final me = client.auth.currentUser?.id;
    var req = client.from('public_profiles').select();
    if (me != null) req = req.neq('id', me);
    final rows = await req.limit(limit);
    return (rows as List)
        .map((r) => PersonResult.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<Map<String, PersonResult>> profilesByIds(Iterable<String> ids) async {
    final list = ids.toSet().toList();
    if (list.isEmpty) return {};
    try {
      final rows = await client.from('public_profiles').select().inFilter('id', list);
      final result = <String, PersonResult>{};
      for (final r in rows as List) {
        final p = PersonResult.fromMap(Map<String, dynamic>.from(r as Map));
        result[p.id] = p;
      }
      return result;
    } catch (_) {
      return {};
    }
  }
}