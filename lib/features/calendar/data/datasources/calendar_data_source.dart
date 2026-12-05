import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/calendar/data/models/calendar_entry.dart';

abstract class CalendarDataSource {
  Future<List<CalendarEntry>> getEntriesForMonth(
      String userId,
      DateTime month,
      );

  /// Creates or replaces the entry for this exact day (one entry per day).
  Future<void> setEntry({
    required String userId,
    required DateTime date,
    String? outfitId,
    String? note,
  });

  Future<void> deleteEntry(String entryId);
}

class CalendarDataSourceImpl implements CalendarDataSource {
  final SupabaseClient supabaseClient;

  CalendarDataSourceImpl({required this.supabaseClient});

  static const _selectWithOutfit =
      '*, outfits(*, outfit_items(pos_x,pos_y,scale,rotation,z_index,wardrobe(*)))';

  String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<List<CalendarEntry>> getEntriesForMonth(
      String userId,
      DateTime month,
      ) async {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final firstOfNextMonth = DateTime(month.year, month.month + 1, 1);

    final response = await supabaseClient
        .from('calendar_entries')
        .select(_selectWithOutfit)
        .eq('user_id', userId)
        .gte('entry_date', _isoDate(firstOfMonth))
        .lt('entry_date', _isoDate(firstOfNextMonth));

    return (response as List)
        .map((json) => CalendarEntry.fromJson(json))
        .toList();
  }

  @override
  Future<void> setEntry({
    required String userId,
    required DateTime date,
    String? outfitId,
    String? note,
  }) async {
    await supabaseClient
        .from('calendar_entries')
        .upsert({
      'user_id': userId,
      'entry_date': _isoDate(date),
      'outfit_id': outfitId,
      'note': note,
    }, onConflict: 'user_id,entry_date');
  }

  @override
  Future<void> deleteEntry(String entryId) async {
    await supabaseClient.from('calendar_entries').delete().eq('id', entryId);
  }
}