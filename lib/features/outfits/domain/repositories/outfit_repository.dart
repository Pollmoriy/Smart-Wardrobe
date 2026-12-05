import 'package:dartz/dartz.dart';
import 'package:mm/core/errors/failure.dart';
import 'package:mm/features/outfits/data/models/outfit_item_placement.dart';
import 'package:mm/features/outfits/data/models/outfit_model.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';

abstract class OutfitRepository {
  Future<Either<Failure, List<OutfitModel>>> getOutfits(String userId);

  Future<Either<Failure, OutfitModel>> createOutfit({
    required String userId,
    String? occasion,
    String? style,
    String? season,
    String? aiExplanation,
    required List<OutfitItemPlacement> placements,
  });

  Future<Either<Failure, void>> deleteOutfit(String outfitId);

  Future<Either<Failure, OutfitModel>> toggleFavorite(
      String outfitId,
      bool isFavorite,
      );

  Future<Either<Failure, Map<String, dynamic>>> suggestOutfit({
    required List<ClothingItemEntity> wardrobeItems,
    required String occasion,
    required String style,
    required String season,
    int? anchorIndex,
  });
}