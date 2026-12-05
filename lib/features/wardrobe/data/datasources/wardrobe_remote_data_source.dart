import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/wardrobe/data/models/clothing_item_model.dart';
import 'package:uuid/uuid.dart';

abstract class WardrobeRemoteDataSource {
  Future<List<ClothingItemModel>> getClothingItems(String userId);
  Future<void> addClothingItem(
      String userId,
      String name,
      String category,
      File imageFile, {
        String? color,
        String? season,
      });
  Future<void> deleteClothingItem(String userId, String itemId);
  Future<ClothingItemModel> updateClothingItem(
      String itemId,
      Map<String, dynamic> updates,
      );
}

class WardrobeRemoteDataSourceImpl implements WardrobeRemoteDataSource {
  final SupabaseClient supabaseClient;

  WardrobeRemoteDataSourceImpl({required this.supabaseClient});

  @override
  Future<void> addClothingItem(
      String userId,
      String name,
      String category,
      File imageFile, {
        String? color,
        String? season,
      }) async {
    try {
      final String itemId = const Uuid().v4();
      final String fileName = '$itemId.${imageFile.path.split('.').last}';
      final String storagePath = 'user_cloths/$userId/$fileName';

      await supabaseClient.storage
          .from('wardrobe')
          .upload(storagePath, imageFile);

      final String imageUrl = supabaseClient.storage
          .from('wardrobe')
          .getPublicUrl(storagePath);

      final model = ClothingItemModel(
        id: itemId,
        name: name,
        category: category,
        imageUrl: imageUrl,
        userId: userId,
        color: color,
        season: season,
      );

      await supabaseClient.from('wardrobe').insert(model.toJson());
    } catch (e) {
      throw Exception('Error adding clothing item: $e');
    }
  }

  @override
  Future<void> deleteClothingItem(String userId, String itemId) async {
    final response = await supabaseClient
        .from('wardrobe')
        .select()
        .eq('id', itemId)
        .eq('user_id', userId)
        .maybeSingle();

    if (response != null) {
      final imageUrl = response['image_url'] as String;
      final storagePath = imageUrl.split('/wardrobe/').last;
      await supabaseClient.storage.from('wardrobe').remove([storagePath]);
    }

    await supabaseClient
        .from('wardrobe')
        .delete()
        .eq('id', itemId)
        .eq('user_id', userId);
  }

  @override
  Future<List<ClothingItemModel>> getClothingItems(String userId) async {
    final response = await supabaseClient
        .from('wardrobe')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((item) => ClothingItemModel.fromJson(item))
        .toList();
  }

  @override
  Future<ClothingItemModel> updateClothingItem(
      String itemId,
      Map<String, dynamic> updates,
      ) async {
    final response = await supabaseClient
        .from('wardrobe')
        .update(updates)
        .eq('id', itemId)
        .select()
        .single();

    return ClothingItemModel.fromJson(response);
  }
}