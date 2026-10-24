import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:mm/core/constants/gemini_config.dart';
import 'package:mm/core/errors/exception.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';

abstract class OutfitAiDataSource {
  /// Returns a map like {"chosen_indices": [0, 3, 7], "explanation": "..."}
  /// where indices refer to the position of the item in [wardrobeItems].
  Future<Map<String, dynamic>> suggestOutfit({
    required List<ClothingItemEntity> wardrobeItems,
    required String occasion,
    required String style,
    required String season,
    int? anchorIndex,
  });
}

class OutfitAiDataSourceImpl implements OutfitAiDataSource {
  final Dio _dio = Dio();

  @override
  Future<Map<String, dynamic>> suggestOutfit({
    required List<ClothingItemEntity> wardrobeItems,
    required String occasion,
    required String style,
    required String season,
    int? anchorIndex,
  }) async {
    final itemList = wardrobeItems
        .asMap()
        .entries
        .map(
          (e) =>
      '${e.key}: ${e.value.name} (category: ${e.value.category}, '
          'color: ${e.value.color ?? "unknown"}, '
          'season: ${e.value.season ?? "unknown"})',
    )
        .join('\n');

    final anchorInstruction = anchorIndex != null
        ? '\n\nIMPORTANT: The outfit MUST include item $anchorIndex — build the rest of the outfit to coordinate with it.'
        : '';

    final prompt =
    '''You are a fashion stylist. From the wardrobe list below, choose the items that make the best complete outfit for the occasion, style and season given.

Occasion: $occasion
Style: $style
Season: $season

Wardrobe items (index: description):
$itemList
$anchorInstruction

Respond ONLY with valid JSON, no markdown formatting, in this exact shape:
{"chosen_indices": [0, 3, 7], "explanation": "one short sentence on why this works"}

Pick 2 to 5 items that form a coherent outfit (ideally a top, a bottom or dress, and shoes when available). Only use indices from the list above.''';

    final response = await _dio.post(
      'https://generativelanguage.googleapis.com/v1beta/models/${GeminiConfig.recommendationModel}:generateContent?key=${GeminiConfig.apiKey}',
      data: {
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {'temperature': 0.8, 'maxOutputTokens': 512},
      },
      options: Options(headers: {'Content-Type': 'application/json'}),
    );

    if (response.statusCode != 200) {
      throw ServerException(
        message: 'AI request failed with status ${response.statusCode}',
      );
    }

    final data = response.data;
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw ServerException(message: 'AI returned no suggestion');
    }

    final parts = candidates[0]['content']['parts'] as List;
    final text = parts.map((p) => p['text'] as String? ?? '').join().trim();

    final cleaned = text
        .replaceAll(RegExp(r'^```json'), '')
        .replaceAll(RegExp(r'^```'), '')
        .replaceAll(RegExp(r'```$'), '')
        .trim();

    try {
      return jsonDecode(cleaned) as Map<String, dynamic>;
    } catch (e) {
      throw ServerException(message: 'Could not parse AI response: $text');
    }
  }
}