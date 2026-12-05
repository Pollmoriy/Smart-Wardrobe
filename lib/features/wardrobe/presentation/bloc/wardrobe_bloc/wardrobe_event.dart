part of 'wardrobe_bloc.dart';

sealed class WardrobeEvent extends Equatable {
  const WardrobeEvent();

  @override
  List<Object?> get props => [];
}

class WardrobeLoadWardrobeItemsEvent extends WardrobeEvent {
  final String userId;
  const WardrobeLoadWardrobeItemsEvent({required this.userId});
}

class WardrobeAddClothingItemEvent extends WardrobeEvent {
  final String userId;
  final String name;
  final String category;
  final File imageFile;
  final String? color;
  final String? season;

  const WardrobeAddClothingItemEvent({
    required this.userId,
    required this.name,
    required this.category,
    required this.imageFile,
    this.color,
    this.season,
  });
}

class WardrobeDeleteClothingItemEvent extends WardrobeEvent {
  final String userId;
  final String itemId;
  const WardrobeDeleteClothingItemEvent({
    required this.userId,
    required this.itemId,
  });
}

class WardrobeUpdateClothingItemEvent extends WardrobeEvent {
  final String userId;
  final String itemId;
  final Map<String, dynamic> updates;

  const WardrobeUpdateClothingItemEvent({
    required this.userId,
    required this.itemId,
    required this.updates,
  });
}

class WardrobeToggleFavoriteEvent extends WardrobeEvent {
  final String userId;
  final String itemId;
  final bool isFavorite;

  const WardrobeToggleFavoriteEvent({
    required this.userId,
    required this.itemId,
    required this.isFavorite,
  });
}