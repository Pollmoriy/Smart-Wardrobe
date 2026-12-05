import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show groupForCategory;

/// A readable error for the user (shown as-is in the UI).
class OutfitAiException implements Exception {
  final String message;
  const OutfitAiException(this.message);

  @override
  String toString() => message;
}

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

/// Calls the `suggest-outfit` Edge Function (the Gemini key lives on the
/// server, never in the app).
class OutfitAiDataSourceImpl implements OutfitAiDataSource {
  OutfitAiDataSourceImpl({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  final _random = Random();
  static const _maxItems = 150;

  Map<String, dynamic> _describe(int index, ClothingItemEntity item) => {
    'i': index,
    'name': item.name,
    'category': item.category,
    'group': groupForCategory(item.category) ?? 'Other',
    'color': item.color,
    'season': item.season,
  };

  @override
  Future<Map<String, dynamic>> suggestOutfit({
    required List<ClothingItemEntity> wardrobeItems,
    required String occasion,
    required String style,
    required String season,
    int? anchorIndex,
  }) async {
    if (wardrobeItems.isEmpty) {
      throw const OutfitAiException(
        'Your closet is empty. Add some items first.',
      );
    }

    // The closet is sorted newest first. Cap the list, but always keep the
    // item the user wants to build around.
    final indices = <int>[
      for (var i = 0; i < wardrobeItems.length && i < _maxItems; i++) i,
    ];
    if (anchorIndex != null && !indices.contains(anchorIndex)) {
      indices.add(anchorIndex);
    }

    try {
      final response = await _client.functions
          .invoke(
        'suggest-outfit',
        body: {
          'occasion': occasion,
          'style': style,
          'season': season,
          'anchor': anchorIndex,
          'nonce': _random.nextInt(100000), // different result on "Regenerate"
          'items': [for (final i in indices) _describe(i, wardrobeItems[i])],
        },
      )
          .timeout(const Duration(seconds: 45));

      final data = response.data;
      if (data is! Map) {
        throw const OutfitAiException('The AI returned an unexpected answer.');
      }
      return {
        'chosen_indices': (data['chosen_indices'] as List?) ?? <dynamic>[],
        'explanation': (data['explanation'] as String?) ?? '',
      };
    } on OutfitAiException {
      rethrow;
    } on TimeoutException {
      throw const OutfitAiException(
        'The AI stylist took too long. Please try again.',
      );
    } catch (e) {
      debugPrint('OutfitAi: suggestion failed - $e');
      throw const OutfitAiException(
        'The AI stylist is unavailable right now. Please try again in a moment.',
      );
    }
  }
}