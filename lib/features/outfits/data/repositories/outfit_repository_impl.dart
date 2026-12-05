import 'package:dartz/dartz.dart';
import 'package:mm/core/errors/failure.dart';
import 'package:mm/features/outfits/data/datasources/outfit_ai_data_source.dart';
import 'package:mm/features/outfits/data/datasources/outfit_remote_data_source.dart';
import 'package:mm/features/outfits/data/models/outfit_item_placement.dart';
import 'package:mm/features/outfits/data/models/outfit_model.dart';
import 'package:mm/features/outfits/domain/repositories/outfit_repository.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';

class OutfitRepositoryImpl implements OutfitRepository {
  final OutfitRemoteDataSource remoteDataSource;
  final OutfitAiDataSource aiDataSource;

  OutfitRepositoryImpl({
    required this.remoteDataSource,
    required this.aiDataSource,
  });

  @override
  Future<Either<Failure, List<OutfitModel>>> getOutfits(String userId) async {
    try {
      final outfits = await remoteDataSource.getOutfits(userId);
      return Right(outfits);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, OutfitModel>> createOutfit({
    required String userId,
    String? occasion,
    String? style,
    String? season,
    String? aiExplanation,
    required List<OutfitItemPlacement> placements,
  }) async {
    try {
      final outfit = await remoteDataSource.createOutfit(
        userId: userId,
        occasion: occasion,
        style: style,
        season: season,
        aiExplanation: aiExplanation,
        placements: placements,
      );
      return Right(outfit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteOutfit(String outfitId) async {
    try {
      await remoteDataSource.deleteOutfit(outfitId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, OutfitModel>> toggleFavorite(
      String outfitId,
      bool isFavorite,
      ) async {
    try {
      final outfit = await remoteDataSource.toggleFavorite(
        outfitId,
        isFavorite,
      );
      return Right(outfit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> suggestOutfit({
    required List<ClothingItemEntity> wardrobeItems,
    required String occasion,
    required String style,
    required String season,
    int? anchorIndex,
  }) async {
    try {
      final result = await aiDataSource.suggestOutfit(
        wardrobeItems: wardrobeItems,
        occasion: occasion,
        style: style,
        season: season,
        anchorIndex: anchorIndex,
      );
      return Right(result);
    } catch (e) {
      return Left(
        ServerFailure(
          e is OutfitAiException
              ? e.message
              : 'Could not build an outfit. Please try again.',
        ),
      );
    }
  }
}