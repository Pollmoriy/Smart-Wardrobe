import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/calendar/data/datasources/calendar_data_source.dart';
import 'package:mm/features/calendar/data/models/calendar_entry.dart';
import 'package:mm/features/outfits/data/datasources/outfit_remote_data_source.dart';
import 'package:mm/features/outfits/data/models/outfit_model.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_arrange_canvas.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/wardrobe/presentation/widgets/clothing_pickers.dart'
    show GlassChoiceChip;

const _weekdayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _weekdayNames = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _relativeLabel(DateTime d) {
  final today = DateTime.now();
  final diff = DateTime.utc(d.year, d.month, d.day)
      .difference(DateTime.utc(today.year, today.month, today.day))
      .inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return _weekdayNames[d.weekday - 1];
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage>
    with SingleTickerProviderStateMixin {
  final _calendarSource = CalendarDataSourceImpl(
    supabaseClient: Supabase.instance.client,
  );
  final _outfitSource = OutfitRemoteDataSourceImpl(
    supabaseClient: Supabase.instance.client,
  );

  String get _userId => Supabase.instance.client.auth.currentUser!.id;

  late DateTime _visibleMonth;
  late DateTime _selectedDay;
  Map<String, CalendarEntry> _entries = {};
  bool _loading = true;
  int _direction = 1; // 1 = forward in time, -1 = backward (for slide anims)

  // Pulses the glow around today's cell.
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  int get _monthKey => _visibleMonth.year * 100 + _visibleMonth.month;

  bool get _isOnToday {
    final now = DateTime.now();
    return _visibleMonth.year == now.year &&
        _visibleMonth.month == now.month &&
        _sameDay(_selectedDay, now);
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
    _selectedDay = _dateOnly(now);
    _loadMonth();
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  Future<void> _loadMonth() async {
    final month = _visibleMonth;
    setState(() => _loading = true);
    try {
      final entries = await _calendarSource.getEntriesForMonth(_userId, month);
      if (!mounted || month != _visibleMonth) return;
      setState(() {
        _entries = {for (final e in entries) dateKey(e.date): e};
        _loading = false;
      });
    } catch (_) {
      if (mounted && month == _visibleMonth) setState(() => _loading = false);
    }
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    final now = DateTime.now();
    setState(() {
      _direction = delta >= 0 ? 1 : -1;
      _visibleMonth = next;
      _entries = {};
      _selectedDay = (next.year == now.year && next.month == now.month)
          ? _dateOnly(now)
          : next;
    });
    _loadMonth();
  }

  void _goToday() {
    HapticFeedback.lightImpact();
    final now = DateTime.now();
    final target = DateTime(now.year, now.month, 1);
    if (target == _visibleMonth) {
      setState(() => _selectedDay = _dateOnly(now));
      return;
    }
    setState(() {
      _direction = target.isAfter(_visibleMonth) ? 1 : -1;
      _visibleMonth = target;
      _entries = {};
      _selectedDay = _dateOnly(now);
    });
    _loadMonth();
  }

  void _onDayTap(DateTime date) {
    if (_sameDay(date, _selectedDay)) {
      _openDaySheet(date);
    } else {
      HapticFeedback.selectionClick();
      setState(() => _selectedDay = date);
    }
  }

  Future<void> _openDaySheet(DateTime day) async {
    final existing = _entries[dateKey(day)];
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _DayEntrySheet(
        date: day,
        existing: existing,
        userId: _userId,
        calendarSource: _calendarSource,
        outfitSource: _outfitSource,
      ),
    );
    if (changed == true) _loadMonth();
  }

  Widget _slideTransition(Widget child, Animation<double> anim) {
    final incoming = child.key == ValueKey(_monthKey);
    final dx = (incoming ? 1 : -1) * _direction * 0.2;
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(begin: Offset(dx, 0), end: Offset.zero)
            .animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 18),
              _buildMonthBar(),
              const SizedBox(height: 10),
              _buildStats(),
              const SizedBox(height: 14),
              _buildGridPanel(),
              const SizedBox(height: 16),
              _buildDayCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PLAN YOUR LOOKS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.8,
                  color: AuthColors.muted,
                ),
              ),
              const SizedBox(height: 2),
              Text('Calendar', style: AuthText.headline.copyWith(fontSize: 38)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: _isOnToday
                ? const SizedBox(key: ValueKey('none'), height: 44)
                : GestureDetector(
              key: const ValueKey('today'),
              onTap: _goToday,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: outfitGlass(radius: 22),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.today_rounded, size: 18, color: AuthColors.ink),
                    SizedBox(width: 6),
                    Text(
                      'Today',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AuthColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthBar() {
    return Row(
      children: [
        AuthGlassIconButton(
          icon: Icons.chevron_left_rounded,
          onTap: () => _changeMonth(-1),
        ),
        Expanded(
          child: ClipRect(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              transitionBuilder: _slideTransition,
              child: Column(
                key: ValueKey(_monthKey),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _monthNames[_visibleMonth.month - 1],
                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      color: AuthColors.ink,
                    ),
                  ),
                  Text(
                    '${_visibleMonth.year}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                      color: AuthColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AuthGlassIconButton(
          icon: Icons.chevron_right_rounded,
          onTap: () => _changeMonth(1),
        ),
      ],
    );
  }

  Widget _statPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: outfitGlass(radius: 18),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AuthColors.violetGlow),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AuthColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    final looks = _entries.values.where((e) => e.outfit != null).length;
    final notes = _entries.values
        .where((e) => e.outfit == null && e.note != null)
        .length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _statPill(Icons.auto_awesome_rounded, '$looks planned'),
        const SizedBox(width: 8),
        _statPill(Icons.edit_note_rounded, '$notes ${notes == 1 ? 'note' : 'notes'}'),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: _loading
              ? const Padding(
            padding: EdgeInsets.only(left: 10),
            child: SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AuthColors.ink,
              ),
            ),
          )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildGridPanel() {
    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -300) {
          _changeMonth(1);
        } else if (v > 300) {
          _changeMonth(-1);
        }
      },
      child: GlassPanel(
        radius: 30,
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
        child: Column(
          children: [
            Row(
              children: _weekdayLabels
                  .map(
                    (d) => Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: AuthColors.muted,
                      ),
                    ),
                  ),
                ),
              )
                  .toList(),
            ),
            const SizedBox(height: 6),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              alignment: Alignment.topCenter,
              child: ClipRect(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  transitionBuilder: _slideTransition,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...previous, if (current != null) current],
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_monthKey),
                    child: _buildGrid(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid() {
    final firstWeekday = _visibleMonth.weekday % 7; // 0=Sun..6=Sat
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final rows = ((firstWeekday + daysInMonth) / 7).ceil();
    final today = _dateOnly(DateTime.now());

    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(2.5),
                    child: AspectRatio(
                      aspectRatio: 0.7,
                      child: _buildCell(
                        r * 7 + c - firstWeekday + 1,
                        daysInMonth,
                        today,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildCell(int dayNum, int daysInMonth, DateTime today) {
    if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox.shrink();
    final date = DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
    final cell = _DayCell(
      day: dayNum,
      isToday: _sameDay(date, today),
      isSelected: _sameDay(date, _selectedDay),
      isPast: date.isBefore(today),
      entry: _entries[dateKey(date)],
      glow: _glow,
      onTap: () => _onDayTap(date),
    );
    // Staggered entrance: later days fade in a little after earlier ones.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 250 + dayNum * 14),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.85 + 0.15 * t, child: child),
      ),
      child: cell,
    );
  }

  Widget _buildDayCard() {
    final d = _selectedDay;
    final entry = _entries[dateKey(d)];
    final isPast = d.isBefore(_dateOnly(DateTime.now()));

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: GlassPanel(
        key: ValueKey('${dateKey(d)}-${entry?.outfit?.id}-${entry?.note}'),
        radius: 30,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _relativeLabel(d).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.8,
                          color: AuthColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${d.day} ${_monthNames[d.month - 1]}',
                        style: const TextStyle(
                          fontFamily: 'serif',
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          color: AuthColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                OutfitGlossyButton(
                  icon: entry == null ? Icons.add_rounded : Icons.edit_rounded,
                  size: 46,
                  onTap: () => _openDaySheet(d),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (entry?.outfit != null)
              _OutfitSummary(outfit: entry!.outfit!, note: entry.note)
            else if (entry?.note != null)
              _NoteBubble(note: entry!.note!)
            else
              GestureDetector(
                onTap: () => _openDaySheet(d),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: outfitGlass(radius: 22),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_available_rounded,
                        size: 22,
                        color: AuthColors.violetGlow,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isPast
                              ? 'Nothing logged for this day.'
                              : 'Nothing planned yet. Pick a look!',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AuthColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── widgets ─────────────────────────

class _DayCell extends StatelessWidget {
  final int day;
  final bool isToday;
  final bool isSelected;
  final bool isPast;
  final CalendarEntry? entry;
  final Animation<double> glow;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.isPast,
    required this.entry,
    required this.glow,
    required this.onTap,
  });

  BoxDecoration _decoration(double g) {
    final hasEntry = entry != null;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      color: isSelected
          ? Colors.white
          : Colors.white.withValues(alpha: isPast && !hasEntry ? 0.35 : 0.65),
      border: Border.all(
        color: isSelected ? AuthColors.ink : Colors.white.withValues(alpha: 0.9),
        width: isSelected ? 1.8 : 1,
      ),
      boxShadow: isToday
          ? [
        BoxShadow(
          color: AuthColors.violetGlow.withValues(alpha: 0.18 + 0.22 * g),
          blurRadius: 10 + 8 * g,
          offset: const Offset(0, 4),
        ),
      ]
          : hasEntry
          ? const [
        BoxShadow(
          color: Color(0x155B3FA0),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ]
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final outfit = entry?.outfit;
    final noteOnly = outfit == null && entry?.note != null;

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 2),
          child: isToday
              ? Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AuthColors.ink,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$day',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          )
              : Text(
            '$day',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isPast ? AuthColors.muted : AuthColors.ink,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: outfit != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: OutfitCollagePreview(items: outfit.items, radius: 9),
            )
                : noteOnly
                ? Container(
              decoration: BoxDecoration(
                color: AuthColors.lilac.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Center(
                child: Icon(
                  Icons.edit_note_rounded,
                  size: 15,
                  color: AuthColors.ink,
                ),
              ),
            )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );

    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: isSelected ? 1.06 : 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: isToday
            ? AnimatedBuilder(
          animation: glow,
          child: content,
          builder: (context, child) =>
              Container(decoration: _decoration(glow.value), child: child),
        )
            : AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: _decoration(0),
          child: content,
        ),
      ),
    );
  }
}

class _OutfitSummary extends StatelessWidget {
  final OutfitModel outfit;
  final String? note;

  const _OutfitSummary({required this.outfit, required this.note});

  Widget _tag(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: outfitGlass(radius: 16),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AuthColors.ink,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 112,
          padding: const EdgeInsets.all(4),
          decoration: outfitGlass(radius: 22),
          child: OutfitCollagePreview(items: outfit.items, radius: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (outfit.occasion != null) _tag(outfit.occasion!),
                  if (outfit.style != null) _tag(outfit.style!),
                  if (outfit.season != null) _tag(outfit.season!),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 12),
                _NoteBubble(note: note!),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _NoteBubble extends StatelessWidget {
  final String note;
  const _NoteBubble({required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: outfitGlass(radius: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.format_quote_rounded, size: 20, color: AuthColors.violetGlow),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              note,
              style: const TextStyle(
                fontStyle: FontStyle.italic,
                fontSize: 13.5,
                height: 1.4,
                color: AuthColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── day sheet ─────────────────────────

class _DayEntrySheet extends StatefulWidget {
  final DateTime date;
  final CalendarEntry? existing;
  final String userId;
  final CalendarDataSource calendarSource;
  final OutfitRemoteDataSource outfitSource;

  const _DayEntrySheet({
    required this.date,
    required this.existing,
    required this.userId,
    required this.calendarSource,
    required this.outfitSource,
  });

  @override
  State<_DayEntrySheet> createState() => _DayEntrySheetState();
}

class _DayEntrySheetState extends State<_DayEntrySheet> {
  late final TextEditingController _noteController;
  List<OutfitModel> _outfits = [];
  bool _loadingOutfits = true;
  String? _selectedOutfitId;
  bool _isSaving = false;
  String? _error;

  static const _quickNotes = ['Work', 'Date night', 'Trip', 'Party', 'Gym'];

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.existing?.note)
      ..addListener(() {
        if (mounted) setState(() {});
      });
    _selectedOutfitId = widget.existing?.outfit?.id;
    _loadOutfits();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadOutfits() async {
    try {
      final outfits = await widget.outfitSource.getOutfits(widget.userId);
      if (mounted) {
        setState(() {
          _outfits = outfits;
          _loadingOutfits = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingOutfits = false);
    }
  }

  Future<void> _save() async {
    final note = _noteController.text.trim();
    if (_selectedOutfitId == null && note.isEmpty) {
      if (widget.existing != null) {
        await _clear();
      } else {
        setState(() => _error = 'Pick an outfit or write a note first');
      }
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.calendarSource.setEntry(
        userId: widget.userId,
        date: widget.date,
        outfitId: _selectedOutfitId,
        note: note.isEmpty ? null : note,
      );
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = 'Could not save: $e';
        });
      }
    }
  }

  Future<void> _clear() async {
    if (widget.existing == null) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.calendarSource.deleteEntry(widget.existing!.id);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = 'Could not clear this day';
        });
      }
    }
  }

  void _setNote(String text) {
    _noteController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: c, width: w),
  );

  @override
  Widget build(BuildContext context) {
    final d = widget.date;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        12,
        12,
        12 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Center(child: OutfitSheetHandle()),
                const SizedBox(height: 16),
                Text(
                  _relativeLabel(d).toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.8,
                    color: AuthColors.muted,
                  ),
                ),
                Text(
                  '${d.day} ${_monthNames[d.month - 1]} ${d.year}',
                  style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 20),
                const OutfitSectionLabel('Outfit'),
                if (_loadingOutfits)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: CircularProgressIndicator(color: AuthColors.ink),
                    ),
                  )
                else if (_outfits.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No saved outfits yet. Create one in the Outfits tab.',
                      style: TextStyle(color: AuthColors.muted),
                    ),
                  )
                else
                  SizedBox(
                    height: 150,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: _outfits.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final outfit = _outfits[index];
                        final selected = _selectedOutfitId == outfit.id;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(
                                  () => _selectedOutfitId =
                              selected ? null : outfit.id,
                            );
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: 100,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              color: Colors.white.withValues(alpha: 0.8),
                              border: Border.all(
                                color: selected ? AuthColors.ink : Colors.white,
                                width: selected ? 2.5 : 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: selected
                                      ? AuthColors.violetGlow
                                      .withValues(alpha: 0.4)
                                      : const Color(0x145B3FA0),
                                  blurRadius: selected ? 16 : 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: Center(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(17),
                                      child: OutfitCollagePreview(
                                        items: outfit.items,
                                        radius: 17,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: AnimatedScale(
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeOutBack,
                                    scale: selected ? 1 : 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AuthColors.ink,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 22),
                const OutfitSectionLabel('Note (optional)'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickNotes
                      .map(
                        (q) => GlassChoiceChip(
                      label: q,
                      selected: _noteController.text == q,
                      onTap: () =>
                          _setNote(_noteController.text == q ? '' : q),
                    ),
                  )
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteController,
                  maxLines: 2,
                  maxLength: 120,
                  cursorColor: AuthColors.ink,
                  style: const TextStyle(fontSize: 15, color: AuthColors.ink),
                  decoration: InputDecoration(
                    hintText: 'e.g. job interview, dinner plans…',
                    hintStyle: TextStyle(
                      color: AuthColors.muted.withValues(alpha: 0.65),
                    ),
                    counterText: '',
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.7),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    border: _border(Colors.white),
                    enabledBorder: _border(Colors.white.withValues(alpha: 0.95)),
                    focusedBorder: _border(AuthColors.ink, 1.3),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: _error == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AuthColors.error,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    if (widget.existing != null) ...[
                      Expanded(
                        child: OutfitGlassButton(
                          label: 'Clear day',
                          icon: Icons.delete_outline_rounded,
                          color: AuthColors.error,
                          onTap: () {
                            if (!_isSaving) _clear();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: AuthPrimaryButton(
                        label: 'Save',
                        loading: _isSaving,
                        onPressed: _save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}