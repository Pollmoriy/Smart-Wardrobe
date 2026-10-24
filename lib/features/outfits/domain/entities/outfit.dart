import 'package:equatable/equatable.dart';
import 'package:mm/features/outfits/domain/entities/outfit_layout_item.dart';

class OutfitEntity extends Equatable {
  final String id;
  final String userId;
  final String? occasion;
  final String? style;
  final String? season;
  final String? aiExplanation;
  final bool isFavorite;
  final DateTime createdAt;
  final List<OutfitLayoutItem> items;

  const OutfitEntity({
    required this.id,
    required this.userId,
    this.occasion,
    this.style,
    this.season,
    this.aiExplanation,
    this.isFavorite = false,
    required this.createdAt,
    this.items = const [],
  });

  @override
  List<Object?> get props => [
    id,
    userId,
    occasion,
    style,
    season,
    aiExplanation,
    isFavorite,
    createdAt,
    items,
  ];
}