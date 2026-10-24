import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:mm/core/constants/gemini_config.dart';

abstract class OutfitDetailDataSource {
  /// Latest saved try-on image for this outfit, or null if none yet.
  Future<String?> getCachedTryOnUrl(String outfitId);

  Future<int> getWornCount(String outfitId);

  /// Increments the worn counter and returns the new value.
  Future<int> markWorn(String outfitId);

  /// Dresses the user's avatar in every garment of the outfit, saves the
  /// result (linked to the outfit) and returns its public URL.
  Future<String> generateAndSaveTryOn({
    required String userId,
    required String outfitId,
    required List<String> garmentUrls,
  });
}

class OutfitDetailDataSourceImpl implements OutfitDetailDataSource {
  final SupabaseClient supabaseClient;
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 150),
    ),
  );
  final _uuid = const Uuid();

  OutfitDetailDataSourceImpl({required this.supabaseClient});

  @override
  Future<String?> getCachedTryOnUrl(String outfitId) async {
    final rows = await supabaseClient
        .from('tryon_results')
        .select('result_image_url')
        .eq('outfit_id', outfitId)
        .order('created_at', ascending: false)
        .limit(1);
    final list = rows as List;
    if (list.isEmpty) return null;
    return list.first['result_image_url'] as String?;
  }

  @override
  Future<int> getWornCount(String outfitId) async {
    final row = await supabaseClient
        .from('outfits')
        .select('worn_count')
        .eq('id', outfitId)
        .maybeSingle();
    return (row?['worn_count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<int> markWorn(String outfitId) async {
    final current = await getWornCount(outfitId);
    final next = current + 1;
    await supabaseClient
        .from('outfits')
        .update({
      'worn_count': next,
      'last_worn_at': DateTime.now().toUtc().toIso8601String(),
    })
        .eq('id', outfitId);
    return next;
  }

  @override
  Future<String> generateAndSaveTryOn({
    required String userId,
    required String outfitId,
    required List<String> garmentUrls,
  }) async {
    if (garmentUrls.isEmpty) {
      throw Exception('This outfit has no items to try on');
    }

    final userRow = await supabaseClient
        .from('users')
        .select('body_photo_url')
        .eq('id', userId)
        .maybeSingle();
    final avatarUrl = userRow?['body_photo_url'] as String?;
    if (avatarUrl == null || avatarUrl.isEmpty) {
      throw Exception(
        'Add a full-body photo first (Try-On tab → your avatar)',
      );
    }

    final avatarBytes = await _download(avatarUrl);
    final garmentBytes = <Uint8List>[];
    for (final url in garmentUrls) {
      garmentBytes.add(await _download(url));
    }

    final resultBytes = await _callGemini(avatarBytes, garmentBytes);

    final path = 'outfit_results/$userId/${_uuid.v4()}.jpg';
    await supabaseClient.storage
        .from('tryon')
        .uploadBinary(
      path,
      resultBytes,
      fileOptions: const FileOptions(
        contentType: 'image/jpeg',
        upsert: true,
      ),
    );
    final resultUrl = supabaseClient.storage.from('tryon').getPublicUrl(path);

    await supabaseClient.from('tryon_results').insert({
      'user_id': userId,
      'user_image_url': avatarUrl,
      'cloth_image_url': garmentUrls.first,
      'result_image_url': resultUrl,
      'outfit_id': outfitId,
    });

    return resultUrl;
  }

  Future<Uint8List> _download(String url) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('Could not load an image (${response.statusCode})');
    }
    return response.bodyBytes;
  }

  String _buildPrompt(int garmentCount) {
    return '''You are a professional AI virtual try-on engine specialized in photorealistic garment transfer.

OBJECTIVE:
Generate ONE ultra-photorealistic image of the person in the PERSON IMAGE wearing ALL $garmentCount garments from the GARMENT IMAGES together, as a single coordinated outfit.

RULES:
- Preserve the exact face, hairstyle, skin tone and body proportions of the person. Do not beautify or alter identity.
- Keep a natural full-body pose and a clean, simple background.
- Dress the person in EVERY garment shown (tops, bottoms, outerwear, shoes, accessories), layering them logically (e.g. jacket over top).
- Garments must follow natural body contours with realistic fabric physics, folds and shadows.
- Preserve garment details: colors, prints, logos, stitching, buttons, zippers.
- Match lighting and shadows between the person and the garments.
- No cartoon or painted look, no extra garments, no duplicated limbs, no multiple outputs.

OUTPUT: exactly ONE high-resolution photorealistic image that looks like a real photograph of the person naturally wearing this outfit.''';
  }

  Future<Uint8List> _callGemini(
      Uint8List avatar,
      List<Uint8List> garments,
      ) async {
    final parts = <Map<String, dynamic>>[
      {'text': _buildPrompt(garments.length)},
      {'text': '\n\nPERSON IMAGE (the person to dress):'},
      {
        'inline_data': {
          'mime_type': 'image/jpeg',
          'data': base64Encode(avatar),
        },
      },
    ];
    for (var i = 0; i < garments.length; i++) {
      parts.add({'text': '\n\nGARMENT ${i + 1} of ${garments.length}:'});
      parts.add({
        'inline_data': {
          'mime_type': 'image/jpeg',
          'data': base64Encode(garments[i]),
        },
      });
    }
    parts.add({
      'text':
      '\n\nNow generate the result: the person wearing ALL of these garments together as one outfit.',
    });

    try {
      final response = await _dio.post(
        'https://generativelanguage.googleapis.com/v1beta/models/${GeminiConfig.imageModel}:generateContent?key=${GeminiConfig.apiKey}',
        data: {
          'contents': [
            {'parts': parts},
          ],
          'generationConfig': {
            'temperature': 1.0,
            'maxOutputTokens': 8192,
            'responseModalities': ['TEXT', 'IMAGE'],
          },
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      final candidates = response.data['candidates'] as List?;
      if (candidates != null && candidates.isNotEmpty) {
        final contentParts =
            (candidates[0]['content']?['parts'] as List?) ?? [];
        for (final part in contentParts) {
          if (part['inlineData'] != null) {
            return base64Decode(part['inlineData']['data'] as String);
          }
        }
        for (final part in contentParts) {
          final text = part['text'] as String?;
          if (text != null && text.isNotEmpty) {
            final shortText = text.length > 200
                ? text.substring(0, 200)
                : text;
            throw Exception('AI could not generate the image: $shortText');
          }
        }
      }
      throw Exception('No image was generated. Please try again.');
    } on DioException catch (e) {
      var message = 'Network error occurred';
      final errorData = e.response?.data;
      if (errorData is Map && errorData['error'] != null) {
        message = errorData['error']['message'] ?? message;
      }
      throw Exception('AI generation failed: $message');
    }
  }
}