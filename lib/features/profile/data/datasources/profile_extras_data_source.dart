import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileExtras {
  final String? bio;
  final String? bannerUrl;
  final String? instagram;
  final String? tiktok;
  final String? pinterest;
  final String? website;

  const ProfileExtras({
    this.bio,
    this.bannerUrl,
    this.instagram,
    this.tiktok,
    this.pinterest,
    this.website,
  });

  factory ProfileExtras.fromMap(Map<String, dynamic>? m) {
    String? s(String key) {
      final v = m?[key];
      if (v is String && v.trim().isNotEmpty) return v.trim();
      return null;
    }

    return ProfileExtras(
      bio: s('bio'),
      bannerUrl: s('banner_url'),
      instagram: s('instagram'),
      tiktok: s('tiktok'),
      pinterest: s('pinterest'),
      website: s('website'),
    );
  }

  bool get hasSocials =>
      instagram != null || tiktok != null || pinterest != null || website != null;
}

class ProfileExtrasDataSource {
  final SupabaseClient client;
  const ProfileExtrasDataSource({required this.client});

  static const _columns = 'bio, banner_url, instagram, tiktok, pinterest, website';

  Future<ProfileExtras> getOwn(String userId) async {
    final row = await client.from('users').select(_columns).eq('id', userId).maybeSingle();
    return ProfileExtras.fromMap(row);
  }

  Future<ProfileExtras> getPublic(String userId) async {
    final row = await client
        .from('public_profile_extras')
        .select(_columns)
        .eq('id', userId)
        .maybeSingle();
    return ProfileExtras.fromMap(row);
  }

  static String? _clean(String? v) {
    final t = v?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  /// Accepts "@name", "name" or a pasted profile URL and keeps just the handle.
  static String? _handle(String? v) {
    var t = v?.trim() ?? '';
    if (t.contains('/')) {
      final parts = t.split('/').where((p) => p.isNotEmpty).toList();
      t = parts.isEmpty ? '' : parts.last;
    }
    t = t.split('?').first;
    if (t.startsWith('@')) t = t.substring(1);
    return t.isEmpty ? null : t;
  }

  Future<void> update(
      String userId, {
        String? bio,
        String? instagram,
        String? tiktok,
        String? pinterest,
        String? website,
      }) async {
    await client.from('users').update({
      'bio': _clean(bio),
      'instagram': _handle(instagram),
      'tiktok': _handle(tiktok),
      'pinterest': _handle(pinterest),
      'website': _clean(website),
    }).eq('id', userId);
  }

  Future<bool> isUsernameTaken(String username, String myId) async {
    final row = await client
        .from('users')
        .select('id')
        .eq('username', username)
        .neq('id', myId)
        .maybeSingle();
    return row != null;
  }

  Future<String> uploadBanner(String userId, File file) async {
    final path = 'banners/$userId.jpg';
    await client.storage.from('avatars').upload(
      path,
      file,
      fileOptions: const FileOptions(upsert: true),
    );
    // Same storage path on re-upload, so add a version to defeat image caches.
    final url =
        '${client.storage.from('avatars').getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
    await client.from('users').update({'banner_url': url}).eq('id', userId);
    return url;
  }

  Future<void> clearBanner(String userId) async {
    await client.from('users').update({'banner_url': null}).eq('id', userId);
  }
}