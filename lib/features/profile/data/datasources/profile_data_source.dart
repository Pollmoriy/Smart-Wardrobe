import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileInfo {
  final String? name;
  final String? username;
  final String? facePhotoUrl;
  final String? bodyPhotoUrl;

  const ProfileInfo({
    this.name,
    this.username,
    this.facePhotoUrl,
    this.bodyPhotoUrl,
  });
}

class ProfileStats {
  final int itemsCount;
  final int outfitsCount;
  final int looksCount;

  const ProfileStats({
    required this.itemsCount,
    required this.outfitsCount,
    required this.looksCount,
  });
}

abstract class ProfileDataSource {
  Future<ProfileInfo> getProfileInfo(String userId);
  Future<ProfileStats> getStats(String userId);
  Future<void> updateProfile({
    required String userId,
    String? name,
    String? username,
  });
  Future<String> uploadAvatarPhoto({
    required String userId,
    required File file,
    required bool isFace,
  });
}

class ProfileDataSourceImpl implements ProfileDataSource {
  final SupabaseClient supabaseClient;

  ProfileDataSourceImpl({required this.supabaseClient});

  @override
  Future<ProfileInfo> getProfileInfo(String userId) async {
    final row = await supabaseClient
        .from('users')
        .select('name, username, face_photo_url, body_photo_url')
        .eq('id', userId)
        .maybeSingle();

    return ProfileInfo(
      name: row?['name'],
      username: row?['username'],
      facePhotoUrl: row?['face_photo_url'],
      bodyPhotoUrl: row?['body_photo_url'],
    );
  }

  @override
  Future<ProfileStats> getStats(String userId) async {
    final results = await Future.wait([
      supabaseClient.from('wardrobe').select('id').eq('user_id', userId),
      supabaseClient.from('outfits').select('id').eq('user_id', userId),
      supabaseClient.from('tryon_results').select('id').eq('user_id', userId),
    ]);

    return ProfileStats(
      itemsCount: (results[0] as List).length,
      outfitsCount: (results[1] as List).length,
      looksCount: (results[2] as List).length,
    );
  }

  @override
  Future<void> updateProfile({
    required String userId,
    String? name,
    String? username,
  }) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (username != null) updates['username'] = username;
    if (updates.isEmpty) return;

    await supabaseClient.from('users').update(updates).eq('id', userId);
  }

  @override
  Future<String> uploadAvatarPhoto({
    required String userId,
    required File file,
    required bool isFace,
  }) async {
    final folder = isFace ? 'faces' : 'bodies';
    final column = isFace ? 'face_photo_url' : 'body_photo_url';
    final path = '$folder/$userId.jpg';

    await supabaseClient.storage
        .from('avatars')
        .upload(
      path,
      file,
      fileOptions: const FileOptions(upsert: true),
    );
    // Same storage path is reused on every upload, so append a version
    // param — otherwise the image cache keeps showing the old photo.
    final url =
        '${supabaseClient.storage.from('avatars').getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';

    await supabaseClient
        .from('users')
        .update({column: url})
        .eq('id', userId);

    return url;
  }
}