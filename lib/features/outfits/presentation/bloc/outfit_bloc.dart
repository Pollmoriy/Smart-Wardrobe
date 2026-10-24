import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mm/features/outfits/data/models/outfit_item_placement.dart';
import 'package:mm/features/outfits/data/models/outfit_model.dart';
import 'package:mm/features/outfits/domain/repositories/outfit_repository.dart';
import 'package:mm/features/wardrobe/domain/entities/clothing_item.dart';

part 'outfit_event.dart';
part 'outfit_state.dart';

class OutfitBloc extends Bloc<OutfitEvent, OutfitState> {
  final OutfitRepository repository;

  OutfitBloc({required this.repository}) : super(OutfitInitialState()) {
    on<OutfitLoadEvent>(_onLoad);
    on<OutfitSuggestAiEvent>(_onSuggestAi);
    on<OutfitSaveEvent>(_onSave);
    on<OutfitDeleteEvent>(_onDelete);
    on<OutfitToggleFavoriteEvent>(_onToggleFavorite);
  }

  Future<void> _onLoad(
      OutfitLoadEvent event,
      Emitter<OutfitState> emit,
      ) async {
    emit(OutfitLoadingState());
    final result = await repository.getOutfits(event.userId);
    result.fold(
          (failure) => emit(OutfitErrorState(message: failure.toString())),
          (outfits) => emit(OutfitLoadedState(outfits: outfits)),
    );
  }

  Future<void> _onSuggestAi(
      OutfitSuggestAiEvent event,
      Emitter<OutfitState> emit,
      ) async {
    emit(OutfitAiSuggestingState());
    final result = await repository.suggestOutfit(
      wardrobeItems: event.wardrobeItems,
      occasion: event.occasion,
      style: event.style,
      season: event.season,
      anchorIndex: event.anchorItemIndex,
    );
    result.fold(
          (failure) => emit(OutfitErrorState(message: failure.toString())),
          (json) {
        final indices = (json['chosen_indices'] as List? ?? [])
            .map((i) => (i as num).toInt())
            .toSet();
        if (event.anchorItemIndex != null) {
          indices.add(event.anchorItemIndex!);
        }
        final explanation = json['explanation'] as String? ?? '';
        final chosenItems = indices
            .where((i) => i >= 0 && i < event.wardrobeItems.length)
            .map((i) => event.wardrobeItems[i])
            .toList();
        emit(
          OutfitAiSuggestedState(
            items: chosenItems,
            explanation: explanation,
            occasion: event.occasion,
            style: event.style,
            season: event.season,
          ),
        );
      },
    );
  }

  Future<void> _onSave(
      OutfitSaveEvent event,
      Emitter<OutfitState> emit,
      ) async {
    emit(OutfitLoadingState());
    final result = await repository.createOutfit(
      userId: event.userId,
      occasion: event.occasion,
      style: event.style,
      season: event.season,
      aiExplanation: event.aiExplanation,
      placements: event.placements,
    );
    await result.fold(
          (failure) async =>
          emit(OutfitErrorState(message: failure.toString())),
          (_) async => _reload(event.userId, emit),
    );
  }

  Future<void> _onDelete(
      OutfitDeleteEvent event,
      Emitter<OutfitState> emit,
      ) async {
    final result = await repository.deleteOutfit(event.outfitId);
    await result.fold(
          (failure) async =>
          emit(OutfitErrorState(message: failure.toString())),
          (_) async => _reload(event.userId, emit),
    );
  }

  Future<void> _onToggleFavorite(
      OutfitToggleFavoriteEvent event,
      Emitter<OutfitState> emit,
      ) async {
    final result = await repository.toggleFavorite(
      event.outfitId,
      event.isFavorite,
    );
    await result.fold(
          (failure) async =>
          emit(OutfitErrorState(message: failure.toString())),
          (_) async => _reload(event.userId, emit),
    );
  }

  Future<void> _reload(String userId, Emitter<OutfitState> emit) async {
    final result = await repository.getOutfits(userId);
    result.fold(
          (failure) => emit(OutfitErrorState(message: failure.toString())),
          (outfits) => emit(OutfitLoadedState(outfits: outfits)),
    );
  }
}