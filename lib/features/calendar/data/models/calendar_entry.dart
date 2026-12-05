import 'package:mm/features/outfits/data/models/outfit_model.dart';

class CalendarEntry {
  final String id;
  final DateTime date;
  final String? note;
  final OutfitModel? outfit;

  const CalendarEntry({
    required this.id,
    required this.date,
    this.note,
    this.outfit,
  });

  factory CalendarEntry.fromJson(Map<String, dynamic> json) {
    return CalendarEntry(
      id: json['id'] ?? '',
      date: DateTime.parse(json['entry_date']),
      note: json['note'],
      outfit: json['outfits'] != null
          ? OutfitModel.fromJson(json['outfits'] as Map<String, dynamic>)
          : null,
    );
  }
}

String dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';