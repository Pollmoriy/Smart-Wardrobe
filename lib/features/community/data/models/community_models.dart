class AuthorProfile {
  final String id;
  final String? name;
  final String? username;
  final String? facePhotoUrl;
  final bool isPrivate;

  const AuthorProfile({
    required this.id,
    this.name,
    this.username,
    this.facePhotoUrl,
    this.isPrivate = false,
  });

  factory AuthorProfile.fromJson(Map<String, dynamic> json) {
    return AuthorProfile(
      id: json['id'] ?? '',
      name: json['name'],
      username: json['username'],
      facePhotoUrl: json['face_photo_url'],
      isPrivate: json['private_account'] ?? false,
    );
  }

  /// What to show as the person's handle in the feed.
  String get handle {
    if (username != null && username!.isNotEmpty) return username!;
    if (name != null && name!.isNotEmpty) return name!;
    return 'user';
  }
}

int _countOf(dynamic value) {
  // PostgREST embeds counts as [{"count": 3}]
  if (value is List && value.isNotEmpty) {
    return (value.first['count'] as num?)?.toInt() ?? 0;
  }
  return 0;
}

class Post {
  final String id;
  final String userId;
  final String imageUrl;
  final String? caption;
  final String? style;
  final String? occasion;
  final String source;
  final DateTime createdAt;
  final int likesCount;
  final int commentsCount;
  final bool likedByMe;
  final bool savedByMe;
  final AuthorProfile? author;

  const Post({
    required this.id,
    required this.userId,
    required this.imageUrl,
    this.caption,
    this.style,
    this.occasion,
    this.source = 'collage',
    required this.createdAt,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.likedByMe = false,
    this.savedByMe = false,
    this.author,
  });

  factory Post.fromJson(
      Map<String, dynamic> json, {
        AuthorProfile? author,
        bool likedByMe = false,
        bool savedByMe = false,
      }) {
    return Post(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      imageUrl: json['image_url'] ?? '',
      caption: json['caption'],
      style: json['style'],
      occasion: json['occasion'],
      source: json['source'] ?? 'collage',
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      likesCount: _countOf(json['post_likes']),
      commentsCount: _countOf(json['post_comments']),
      likedByMe: likedByMe,
      savedByMe: savedByMe,
      author: author,
    );
  }

  Post copyWith({
    int? likesCount,
    int? commentsCount,
    bool? likedByMe,
    bool? savedByMe,
  }) {
    return Post(
      id: id,
      userId: userId,
      imageUrl: imageUrl,
      caption: caption,
      style: style,
      occasion: occasion,
      source: source,
      createdAt: createdAt,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      likedByMe: likedByMe ?? this.likedByMe,
      savedByMe: savedByMe ?? this.savedByMe,
      author: author,
    );
  }
}

class PostComment {
  final String id;
  final String postId;
  final String userId;
  final String body;
  final DateTime createdAt;
  final AuthorProfile? author;

  const PostComment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.body,
    required this.createdAt,
    this.author,
  });

  factory PostComment.fromJson(
      Map<String, dynamic> json, {
        AuthorProfile? author,
      }) {
    return PostComment(
      id: json['id'] ?? '',
      postId: json['post_id'] ?? '',
      userId: json['user_id'] ?? '',
      body: json['body'] ?? '',
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      author: author,
    );
  }
}