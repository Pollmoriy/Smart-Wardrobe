import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/outfits/data/models/outfit_item_placement.dart';
import 'package:mm/features/outfits/data/models/outfit_model.dart';
import 'package:flutter/foundation.dart';

abstract class OutfitRemoteDataSource {
  Future<List<OutfitModel>> getOutfits(String userId);
  Future<OutfitModel> createOutfit({
    required String userId,
    String? occasion,
    String? style,
    String? season,
    String? aiExplanation,
    required List<OutfitItemPlacement> placements,
  });
  Future<void> deleteOutfit(String outfitId);
  Future<OutfitModel> toggleFavorite(String outfitId, bool isFavorite);
}

class OutfitRemoteDataSourceImpl implements OutfitRemoteDataSource {
  final SupabaseClient supabaseClient;

  OutfitRemoteDataSourceImpl({required this.supabaseClient});

  // Pulls each outfit together with its linked wardrobe items AND each
  // item's saved collage layout (position/scale/rotation) in one query.
  static const _selectWithItems =
      '*, outfit_items(pos_x,pos_y,scale,rotation,z_index,wardrobe(*))';

  @override
  Future<List<OutfitModel>> getOutfits(String userId) async {
    final response = await supabaseClient
        .from('outfits')
        .select(_selectWithItems)
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => OutfitModel.fromJson(json))
        .toList();
  }

  @override
  Future<OutfitModel> createOutfit({
    required String userId,
    String? occasion,
    String? style,
    String? season,
    String? aiExplanation,
    required List<OutfitItemPlacement> placements,
  }) async {
    final outfitRow = await supabaseClient
        .from('outfits')
        .insert({
      'user_id': userId,
      'occasion': occasion,
      'style': style,
      'season': season,
      'ai_explanation': aiExplanation,
    })
        .select()
        .single();

    final outfitId = outfitRow['id'] as String;

    if (placements.isNotEmpty) {
      try {
        await supabaseClient.from('outfit_items').insert(
          placements
              .map((p) => {
            'outfit_id': outfitId,
            'wardrobe_item_id': p.itemId,
            'pos_x': p.x,
            'pos_y': p.y,
            'scale': p.scale,
            'rotation': p.rotation,
            'z_index': p.zIndex,
          })
              .toList(),
        );
      } catch (e) {
        // Don't leave an empty outfit behind.
        await supabaseClient.from('outfits').delete().eq('id', outfitId);
        rethrow;
      }
    }

    final full = await supabaseClient
        .from('outfits')
        .select(_selectWithItems)
        .eq('id', outfitId)
        .single();

    return OutfitModel.fromJson(full);
  }

  @override
  Future<void> deleteOutfit(String outfitId) async {
    // Try-on images of this outfit show the user's body: delete them as well.
    try {
      final rows = await supabaseClient
          .from('tryon_results')
          .select('result_image_url')
          .eq('outfit_id', outfitId);
      final paths = <String>[
        for (final r in rows as List)
          if (r['result_image_url'] is String &&
              (r['result_image_url'] as String).contains('/tryon/'))
            (r['result_image_url'] as String)
                .split('/tryon/')
                .last
                .split('?')
                .first,
      ];
      if (paths.isNotEmpty) {
        await supabaseClient.storage.from('tryon').remove(paths);
      }
      await supabaseClient.from('tryon_results').delete().eq('outfit_id', outfitId);
    } catch (e) {
      debugPrint('Outfits: try-on cleanup failed - $e');
    }
    await supabaseClient.from('outfits').delete().eq('id', outfitId);
  }

  @override
  Future<OutfitModel> toggleFavorite(String outfitId, bool isFavorite) async {
    await supabaseClient
        .from('outfits')
        .update({'is_favorite': isFavorite})
        .eq('id', outfitId);

    final full = await supabaseClient
        .from('outfits')
        .select(_selectWithItems)
        .eq('id', outfitId)
        .single();

    return OutfitModel.fromJson(full);
  }
}