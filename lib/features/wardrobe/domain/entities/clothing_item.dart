import 'package:equatable/equatable.dart';

class ClothingItemEntity extends Equatable {
  final String id;
  final String name;
  final String category;
  final String imageUrl;
  final String userId;
  final String? color;
  final String? season;
  final String? style;
  final bool isFavorite;

  const ClothingItemEntity({
    required this.id,
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.userId,
    this.color,
    this.season,
    this.style,
    this.isFavorite = false,
  });

  @override
  List<Object?> get props => [
    id,
    name,
    category,
    imageUrl,
    userId,
    color,
    season,
    style,
    isFavorite,
  ];
}