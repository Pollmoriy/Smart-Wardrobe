part of 'outfit_bloc.dart';

abstract class OutfitState extends Equatable {
  const OutfitState();

  @override
  List<Object?> get props => [];
}

class OutfitInitialState extends OutfitState {}

class OutfitLoadingState extends OutfitState {}

class OutfitLoadedState extends OutfitState {
  final List<OutfitModel> outfits;

  const OutfitLoadedState({required this.outfits});

  @override
  List<Object?> get props => [outfits];
}

class OutfitAiSuggestingState extends OutfitState {}

/// Preview of an AI-generated outfit — not yet saved. The UI shows this and
/// lets the user confirm (dispatch OutfitSaveEvent) or regenerate.
class OutfitAiSuggestedState extends OutfitState {
  final List<ClothingItemEntity> items;
  final String explanation;
  final String occasion;
  final String style;
  final String season;

  const OutfitAiSuggestedState({
    required this.items,
    required this.explanation,
    required this.occasion,
    required this.style,
    required this.season,
  });

  @override
  List<Object?> get props => [items, explanation, occasion, style, season];
}

class OutfitErrorState extends OutfitState {
  final String message;

  const OutfitErrorState({required this.message});

  @override
  List<Object?> get props => [message];
}