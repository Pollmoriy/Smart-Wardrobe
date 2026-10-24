part of 'outfit_bloc.dart';

abstract class OutfitEvent extends Equatable {
  const OutfitEvent();

  @override
  List<Object?> get props => [];
}

class OutfitLoadEvent extends OutfitEvent {
  final String userId;
  const OutfitLoadEvent({required this.userId});

  @override
  List<Object?> get props => [userId];
}

class OutfitSuggestAiEvent extends OutfitEvent {
  final List<ClothingItemEntity> wardrobeItems;
  final String occasion;
  final String style;
  final String season;
  final int? anchorItemIndex;

  const OutfitSuggestAiEvent({
    required this.wardrobeItems,
    required this.occasion,
    required this.style,
    required this.season,
    this.anchorItemIndex,
  });

  @override
  List<Object?> get props => [
    wardrobeItems,
    occasion,
    style,
    season,
    anchorItemIndex,
  ];
}

class OutfitSaveEvent extends OutfitEvent {
  final String userId;
  final String? occasion;
  final String? style;
  final String? season;
  final String? aiExplanation;
  final List<OutfitItemPlacement> placements;

  const OutfitSaveEvent({
    required this.userId,
    this.occasion,
    this.style,
    this.season,
    this.aiExplanation,
    required this.placements,
  });

  @override
  List<Object?> get props => [
    userId,
    occasion,
    style,
    season,
    aiExplanation,
    placements,
  ];
}

class OutfitDeleteEvent extends OutfitEvent {
  final String userId;
  final String outfitId;

  const OutfitDeleteEvent({required this.userId, required this.outfitId});

  @override
  List<Object?> get props => [userId, outfitId];
}

class OutfitToggleFavoriteEvent extends OutfitEvent {
  final String userId;
  final String outfitId;
  final bool isFavorite;

  const OutfitToggleFavoriteEvent({
    required this.userId,
    required this.outfitId,
    required this.isFavorite,
  });

  @override
  List<Object?> get props => [userId, outfitId, isFavorite];
}