import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:mm/features/community/data/models/community_models.dart';

enum FeedScope { forYou, following, saved, user }

class CommunityDataSource {
  final SupabaseClient client;

  CommunityDataSource({required this.client});

  // ---------------------------------------------------------------- feed

  Future<List<Post>> getPosts({
    required String myId,
    FeedScope scope = FeedScope.forYou,
    String? userId,
    String? style,
    String? occasion,
    int limit = 40,
  }) async {
    List<String>? postIds;
    List<String>? authorIds;

    if (scope == FeedScope.following) {
      final rows = await client
          .from('follows')
          .select('following_id')
          .eq('follower_id', myId);
      authorIds = (rows as List).map((r) => r['following_id'] as String).toList();
      if (authorIds.isEmpty) return [];
    } else if (scope == FeedScope.saved) {
      final rows = await client
          .from('saved_posts')
          .select('post_id')
          .eq('user_id', myId);
      postIds = (rows as List).map((r) => r['post_id'] as String).toList();
      if (postIds.isEmpty) return [];
    }

    var query = client
        .from('posts')
        .select('*, post_likes(count), post_comments(count)');
    if (postIds != null) query = query.inFilter('id', postIds);
    if (authorIds != null) query = query.inFilter('user_id', authorIds);
    if (scope == FeedScope.user && userId != null) {
      query = query.eq('user_id', userId);
    }
    if (style != null) query = query.eq('style', style);
    if (occasion != null) query = query.eq('occasion', occasion);

    final data = await query.order('created_at', ascending: false).limit(limit);
    return _hydrate(myId, data as List);
  }

  /// Adds author profiles and my own like/save flags to raw post rows.
  Future<List<Post>> _hydrate(String myId, List rows) async {
    if (rows.isEmpty) return [];
    final ids = rows.map((r) => r['id'] as String).toList();
    final authorIds = rows.map((r) => r['user_id'] as String).toSet().toList();

    final results = await Future.wait<dynamic>([
      client
          .from('post_likes')
          .select('post_id')
          .eq('user_id', myId)
          .inFilter('post_id', ids),
      client
          .from('saved_posts')
          .select('post_id')
          .eq('user_id', myId)
          .inFilter('post_id', ids),
      _authorsFor(authorIds),
    ]);

    final liked = {
      for (final r in results[0] as List) r['post_id'] as String,
    };
    final saved = {
      for (final r in results[1] as List) r['post_id'] as String,
    };
    final authors = results[2] as Map<String, AuthorProfile>;

    return rows
        .map(
          (r) => Post.fromJson(
        r as Map<String, dynamic>,
        author: authors[r['user_id']],
        likedByMe: liked.contains(r['id']),
        savedByMe: saved.contains(r['id']),
      ),
    )
        .toList();
  }

  Future<Map<String, AuthorProfile>> _authorsFor(List<String> ids) async {
    if (ids.isEmpty) return {};
    final rows = await client
        .from('public_profiles')
        .select()
        .inFilter('id', ids);
    return {
      for (final r in rows as List)
        r['id'] as String: AuthorProfile.fromJson(r as Map<String, dynamic>),
    };
  }

  // ------------------------------------------------------ likes / saves

  Future<void> setLiked(String postId, String myId, bool liked) async {
    if (liked) {
      await client.from('post_likes').upsert({
        'post_id': postId,
        'user_id': myId,
      }, onConflict: 'post_id,user_id');
    } else {
      await client
          .from('post_likes')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', myId);
    }
  }

  Future<void> setSaved(String postId, String myId, bool saved) async {
    if (saved) {
      await client.from('saved_posts').upsert({
        'post_id': postId,
        'user_id': myId,
      }, onConflict: 'post_id,user_id');
    } else {
      await client
          .from('saved_posts')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', myId);
    }
  }

  // ------------------------------------------------------------ comments

  Future<List<PostComment>> getComments(String postId) async {
    final rows = await client
        .from('post_comments')
        .select()
        .eq('post_id', postId)
        .order('created_at', ascending: true);
    final list = rows as List;
    final authors = await _authorsFor(
      list.map((r) => r['user_id'] as String).toSet().toList(),
    );
    return list
        .map(
          (r) => PostComment.fromJson(
        r as Map<String, dynamic>,
        author: authors[r['user_id']],
      ),
    )
        .toList();
  }

  Future<void> addComment(String postId, String myId, String body) async {
    await client.from('post_comments').insert({
      'post_id': postId,
      'user_id': myId,
      'body': body,
    });
  }

  Future<void> deleteComment(String commentId) async {
    await client.from('post_comments').delete().eq('id', commentId);
  }

  // -------------------------------------------------------------- posts

  Future<String> uploadPostImage(String userId, Uint8List bytes) async {
    final path = '$userId/${const Uuid().v4()}.png';
    await client.storage
        .from('posts')
        .uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/png'),
    );
    return client.storage.from('posts').getPublicUrl(path);
  }

  Future<void> createPost({
    required String userId,
    required String imageUrl,
    String? caption,
    String? style,
    String? occasion,
    required String source,
  }) async {
    await client.from('posts').insert({
      'user_id': userId,
      'image_url': imageUrl,
      'caption': caption,
      'style': style,
      'occasion': occasion,
      'source': source,
    });
  }

  Future<void> deletePost(Post post) async {
    await client.from('posts').delete().eq('id', post.id);

    // Only collage snapshots live in the posts bucket; try-on images belong
    // to the try-on bucket and are left alone.
    const marker = '/object/public/posts/';
    final i = post.imageUrl.indexOf(marker);
    if (i != -1) {
      final path = post.imageUrl.substring(i + marker.length).split('?').first;
      try {
        await client.storage.from('posts').remove([path]);
      } catch (_) {}
    }
  }

  Future<void> reportPost(String postId, String myId, String reason) async {
    await client.from('post_reports').insert({
      'post_id': postId,
      'reporter_id': myId,
      'reason': reason,
    });
  }

  /// URLs of the user's generated try-on images, newest first.
  Future<List<String>> getMyTryOnImages(String userId) async {
    final rows = await client
        .from('tryon_results')
        .select('result_image_url')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(60);
    return (rows as List).map((r) => r['result_image_url'] as String).toList();
  }

  // ------------------------------------------------------------ profiles

  Future<AuthorProfile?> getAuthor(String userId) async {
    final row = await client
        .from('public_profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : AuthorProfile.fromJson(row);
  }

  Future<bool> isFollowing(String myId, String targetId) async {
    final row = await client
        .from('follows')
        .select('follower_id')
        .eq('follower_id', myId)
        .eq('following_id', targetId)
        .maybeSingle();
    return row != null;
  }

  Future<void> setFollowing(String myId, String targetId, bool follow) async {
    if (follow) {
      await client.from('follows').upsert({
        'follower_id': myId,
        'following_id': targetId,
      }, onConflict: 'follower_id,following_id');
    } else {
      await client
          .from('follows')
          .delete()
          .eq('follower_id', myId)
          .eq('following_id', targetId);
    }
  }

  Future<({int followers, int following})> getFollowCounts(
      String userId,
      ) async {
    final results = await Future.wait<dynamic>([
      client.from('follows').select('follower_id').eq('following_id', userId),
      client.from('follows').select('following_id').eq('follower_id', userId),
    ]);
    return (
    followers: (results[0] as List).length,
    following: (results[1] as List).length,
    );
  }
}