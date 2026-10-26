import 'dart:math' as math;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/community/data/datasources/follows_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';

/// What we know about the user's taste.
class RecoProfile {
  /// Styles picked during onboarding.
  final Set<String> styles;

  /// Learned from likes, bookmarks and pins (style -> weight).
  final Map<String, double> styleAffinity;
  final Map<String, double> occasionAffinity;

  /// People I follow.
  final Set<String> followed;

  const RecoProfile({
    this.styles = const {},
    this.styleAffinity = const {},
    this.occasionAffinity = const {},
    this.followed = const {},
  });
}

class _Scored {
  final Post post;
  final double score;
  const _Scored(this.post, this.score);
}

class RecommendationService {
  final SupabaseClient client;
  const RecommendationService({required this.client});

  Future<RecoProfile> loadProfile(String myId) async {
    final styles = <String>{};
    final styleAff = <String, double>{};
    final occAff = <String, double>{};
    var followed = <String>{};

    // 1) Explicit taste: styles chosen during onboarding.
    try {
      final row = await client
          .from('users')
          .select('style_preferences')
          .eq('id', myId)
          .maybeSingle();
      styles.addAll(((row?['style_preferences'] as List?) ?? const []).whereType<String>());
    } catch (_) {}

    void bump(dynamic post, double w) {
      if (post is! Map) return;
      final s = post['style'];
      final o = post['occasion'];
      if (s is String && s.isNotEmpty) styleAff[s] = (styleAff[s] ?? 0) + w;
      if (o is String && o.isNotEmpty) occAff[o] = (occAff[o] ?? 0) + w;
    }

    // 2) Implicit taste: what I like, bookmark and pin.
    try {
      final rows = await client
          .from('post_likes')
          .select('posts(style, occasion)')
          .eq('user_id', myId)
          .limit(100);
      for (final r in rows as List) {
        bump((r as Map)['posts'], 1);
      }
    } catch (_) {}
    try {
      final rows = await client
          .from('saved_posts')
          .select('posts(style, occasion)')
          .eq('user_id', myId)
          .limit(100);
      for (final r in rows as List) {
        bump((r as Map)['posts'], 1.5);
      }
    } catch (_) {}
    try {
      final rows = await client
          .from('board_posts')
          .select('posts(style, occasion), boards!inner(user_id)')
          .eq('boards.user_id', myId)
          .limit(100);
      for (final r in rows as List) {
        bump((r as Map)['posts'], 2);
      }
    } catch (_) {}

    // 3) Social graph.
    try {
      final following = await FollowsDataSource(client: client).getFollowing(myId);
      followed = following.map((p) => p.id).toSet();
    } catch (_) {}

    return RecoProfile(
      styles: styles,
      styleAffinity: styleAff,
      occasionAffinity: occAff,
      followed: followed,
    );
  }

  double _score(Post p, RecoProfile r, String myId, DateTime now) {
    var s = 0.0;

    // Taste
    if (p.style != null && r.styles.contains(p.style)) s += 3.0;
    s += math.min(r.styleAffinity[p.style] ?? 0, 6) * 0.35;
    s += math.min(r.occasionAffinity[p.occasion] ?? 0, 6) * 0.1;

    // Social
    if (r.followed.contains(p.userId)) s += 2.5;

    // Quality: log scale so one viral post does not drown everything
    s += math.log(1 + p.likesCount + 2 * p.commentsCount) * 0.9;

    // Freshness: fades over a few days
    final hours = now.difference(p.createdAt).inHours.clamp(0, 24 * 60);
    s += 2.2 * math.exp(-hours / 96);

    // Already mine / already reacted to
    if (p.userId == myId) s -= 3.0;
    if (p.likedByMe || p.savedByMe) s -= 1.2;

    // Tiny stable jitter so ties do not always resolve the same way
    s += ((p.id.hashCode.abs() % 97) / 97) * 0.4;
    return s;
  }

  /// Sorts the loaded posts by relevance, then spreads them out so the feed
  /// does not become a wall of one author or one style.
  List<Post> rank(List<Post> posts, RecoProfile r, {required String myId}) {
    if (posts.length < 2) return posts;
    final now = DateTime.now();
    final scored = posts.map((p) => _Scored(p, _score(p, r, myId, now))).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    final pool = [...scored];
    final out = <Post>[];

    bool authorOk(Post p) =>
        !out.reversed.take(2).any((o) => o.userId == p.userId);
    bool styleOk(Post p) =>
        p.style == null ||
            out.length < 3 ||
            !out.reversed.take(3).every((o) => o.style == p.style);
    bool isDiscovery(Post p) =>
        !(r.styles.contains(p.style) || (r.styleAffinity[p.style] ?? 0) > 0);

    while (pool.isNotEmpty) {
      var pick = -1;
      // Every 5th slot is an exploration slot: something outside my usual taste.
      if (out.length % 5 == 4) {
        pick = pool.indexWhere(
              (s) => isDiscovery(s.post) && authorOk(s.post) && styleOk(s.post),
        );
      }
      if (pick < 0) {
        pick = pool.indexWhere((s) => authorOk(s.post) && styleOk(s.post));
      }
      if (pick < 0) pick = 0;
      out.add(pool.removeAt(pick).post);
    }
    return out;
  }

  /// Short label explaining why a post is in the feed (null = no special reason).
  String? reasonFor(Post p, RecoProfile r, {required String myId}) {
    if (p.userId == myId) return null;
    if (r.followed.contains(p.userId)) return 'Following';
    final s = p.style;
    if (s != null && r.styles.contains(s)) return s;
    if (s != null && (r.styleAffinity[s] ?? 0) >= 2) return s;
    return null;
  }
}