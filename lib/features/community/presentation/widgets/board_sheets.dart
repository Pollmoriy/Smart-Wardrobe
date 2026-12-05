import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/community/data/datasources/boards_data_source.dart';
import 'package:mm/features/community/data/models/community_models.dart';
import 'package:mm/features/community/presentation/widgets/community_ui.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';
import 'package:mm/features/profile/presentation/widgets/profile_widgets.dart';

String visibilityLabel(BoardVisibility v) {
  switch (v) {
    case BoardVisibility.private:
      return 'Private';
    case BoardVisibility.profile:
      return 'On profile';
    case BoardVisibility.community:
      return 'In Community';
  }
}

IconData visibilityIcon(BoardVisibility v) {
  switch (v) {
    case BoardVisibility.private:
      return Icons.lock_outline_rounded;
    case BoardVisibility.profile:
      return Icons.person_outline_rounded;
    case BoardVisibility.community:
      return Icons.public_rounded;
  }
}

String _visibilityHint(BoardVisibility v) {
  switch (v) {
    case BoardVisibility.private:
      return 'Only you can see this board.';
    case BoardVisibility.profile:
      return 'Anyone who opens your profile can see it.';
    case BoardVisibility.community:
      return 'Shown on your profile and in the Community feed, where anyone can discover it.';
  }
}

Widget _boardThumb(Board b, {double size = 54}) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      width: size,
      height: size,
      child: b.covers.isEmpty
          ? Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [AuthColors.lilac, AuthColors.pink]),
        ),
        child: const Icon(Icons.dashboard_rounded, color: Colors.white, size: 22),
      )
          : CachedNetworkImage(imageUrl: b.covers.first, fit: BoxFit.cover),
    ),
  );
}

/// Create or edit a board. Returns the saved board, or null if dismissed.
Future<Board?> showBoardEditor(
    BuildContext context, {
      required BoardsDataSource source,
      required String userId,
      Board? existing,
      String? addPostId,
      BoardVisibility defaultVisibility = BoardVisibility.profile,
    }) {
  return showModalBottomSheet<Board>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BoardEditorSheet(
      source: source,
      userId: userId,
      existing: existing,
      addPostId: addPostId,
      defaultVisibility: defaultVisibility,
    ),
  );
}

class _BoardEditorSheet extends StatefulWidget {
  final BoardsDataSource source;
  final String userId;
  final Board? existing;
  final String? addPostId;
  final BoardVisibility defaultVisibility;

  const _BoardEditorSheet({
    required this.source,
    required this.userId,
    required this.existing,
    required this.addPostId,
    required this.defaultVisibility,
  });

  @override
  State<_BoardEditorSheet> createState() => _BoardEditorSheetState();
}

class _BoardEditorSheetState extends State<_BoardEditorSheet> {
  late final TextEditingController _name =
  TextEditingController(text: widget.existing?.name);
  late final TextEditingController _desc =
  TextEditingController(text: widget.existing?.description);
  late BoardVisibility _vis = widget.existing?.visibility ?? widget.defaultVisibility;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give your board a name');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final desc = _desc.text.trim().isEmpty ? null : _desc.text.trim();
      final Board result;
      final existing = widget.existing;
      if (existing == null) {
        result = await widget.source.createBoard(
          userId: widget.userId,
          name: name,
          description: desc,
          visibility: _vis,
        );
        if (widget.addPostId != null) {
          await widget.source.addPost(result.id, widget.addPostId!);
        }
      } else {
        await widget.source.updateBoard(
          existing.id,
          name: name,
          description: desc,
          visibility: _vis,
        );
        result = Board(
          id: existing.id,
          userId: existing.userId,
          name: name,
          description: desc,
          visibility: _vis,
          covers: existing.covers,
          pinCount: existing.pinCount,
          owner: existing.owner,
        );
      }
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save board: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    const order = BoardVisibility.values;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        12,
        12,
        12 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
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
                  editing ? 'Edit board' : 'New board',
                  style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 20),
                GlassTextField(
                  label: 'Name',
                  hint: 'e.g. Autumn layers',
                  controller: _name,
                  maxLength: 60,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                GlassTextField(
                  label: 'Description (optional)',
                  hint: 'What is this board about?',
                  controller: _desc,
                  maxLines: 3,
                  maxLength: 200,
                ),
                const SizedBox(height: 18),
                const OutfitSectionLabel('Who can see it'),
                GlassSegmented(
                  labels: const ['Private', 'Profile', 'Community'],
                  index: order.indexOf(_vis),
                  onChanged: (i) => setState(() => _vis = order[i]),
                ),
                const SizedBox(height: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Row(
                    key: ValueKey(_vis),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(visibilityIcon(_vis), size: 16, color: AuthColors.violetGlow),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _visibilityHint(_vis),
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: AuthColors.muted,
                          ),
                        ),
                      ),
                    ],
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
                      style: const TextStyle(fontSize: 12.5, color: AuthColors.error),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                AuthPrimaryButton(
                  label: editing ? 'Save changes' : 'Create board',
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Save to board": toggle a post on any of my boards, or create a new one.
/// Pass either [post] or [postId].
Future<void> showSaveToBoardSheet(
    BuildContext context, {
      Post? post,
      String? postId,
      required String myId,
    }) {
  final id = postId ?? post!.id;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SaveToBoardSheet(postId: id, myId: myId),
  );
}

class _SaveToBoardSheet extends StatefulWidget {
  final String postId;
  final String myId;

  const _SaveToBoardSheet({required this.postId, required this.myId});

  @override
  State<_SaveToBoardSheet> createState() => _SaveToBoardSheetState();
}

class _SaveToBoardSheetState extends State<_SaveToBoardSheet> {
  final _source = BoardsDataSource(client: Supabase.instance.client);
  List<Board> _boards = [];
  Set<String> _in = {};
  bool _loading = true;
  String? _busyId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final boards = await _source.getBoards(widget.myId, includePrivate: true);
      final ids = await _source.boardIdsContaining(widget.postId);
      if (!mounted) return;
      setState(() {
        _boards = boards;
        _in = ids.where((id) => boards.any((b) => b.id == id)).toSet();
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load your boards';
        });
      }
    }
  }

  Future<void> _toggle(Board b) async {
    if (_busyId != null) return;
    final has = _in.contains(b.id);
    HapticFeedback.selectionClick();
    setState(() {
      _busyId = b.id;
      _error = null;
      has ? _in.remove(b.id) : _in.add(b.id);
    });
    try {
      if (has) {
        await _source.removePost(b.id, widget.postId);
      } else {
        await _source.addPost(b.id, widget.postId);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          has ? _in.add(b.id) : _in.remove(b.id);
          _error = 'Could not update the board';
        });
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _create() async {
    final created = await showBoardEditor(
      context,
      source: _source,
      userId: widget.myId,
      addPostId: widget.postId,
    );
    if (created != null) {
      setState(() => _loading = true);
      await _load();
    }
  }

  Widget _boardRow(Board b) {
    final selected = _in.contains(b.id);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggle(b),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            _boardThumb(b),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                  Text(
                    '${b.pinCount} ${b.pinCount == 1 ? 'pin' : 'pins'} · ${visibilityLabel(b.visibility)}',
                    style: const TextStyle(fontSize: 12.5, color: AuthColors.muted),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AuthColors.ink : Colors.white.withValues(alpha: 0.8),
                border: Border.all(
                  color: selected ? AuthColors.ink : AuthColors.ink.withValues(alpha: 0.15),
                ),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Icon(
                  selected ? Icons.check_rounded : Icons.add_rounded,
                  key: ValueKey(selected),
                  size: 19,
                  color: selected ? Colors.white : AuthColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: OutfitSheetHandle()),
                const SizedBox(height: 16),
                const Text(
                  'Save to board',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                GlassOptionTile(
                  icon: Icons.add_rounded,
                  title: 'Create new board',
                  onTap: _create,
                ),
                const SizedBox(height: 8),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator(color: AuthColors.ink)),
                  )
                else if (_boards.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'You have no boards yet. Create your first one above.',
                      style: TextStyle(color: AuthColors.muted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: _boards.map(_boardRow).toList(),
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      style: const TextStyle(fontSize: 12.5, color: AuthColors.error),
                    ),
                  ),
                const SizedBox(height: 14),
                AuthPrimaryButton(
                  label: 'Done',
                  loading: false,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Choose which of my boards are shown in the Community feed.
Future<void> showPublishBoardsSheet(BuildContext context, {required String myId}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PublishBoardsSheet(myId: myId),
  );
}

class _PublishBoardsSheet extends StatefulWidget {
  final String myId;
  const _PublishBoardsSheet({required this.myId});

  @override
  State<_PublishBoardsSheet> createState() => _PublishBoardsSheetState();
}

class _PublishBoardsSheetState extends State<_PublishBoardsSheet> {
  final _source = BoardsDataSource(client: Supabase.instance.client);
  List<Board> _boards = [];
  bool _loading = true;
  String? _busyId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final boards = await _source.getBoards(widget.myId, includePrivate: true);
      if (!mounted) return;
      setState(() {
        _boards = boards;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load your boards';
        });
      }
    }
  }

  Future<void> _toggle(Board b) async {
    if (_busyId != null) return;
    HapticFeedback.selectionClick();
    final next =
    b.isPublished ? BoardVisibility.profile : BoardVisibility.community;
    setState(() {
      _busyId = b.id;
      _error = null;
    });
    try {
      await _source.setVisibility(b.id, next);
      if (mounted) {
        setState(() {
          _boards = _boards
              .map((x) => x.id == b.id ? x.copyWith(visibility: next) : x)
              .toList();
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not update the board');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _create() async {
    final created = await showBoardEditor(
      context,
      source: _source,
      userId: widget.myId,
      defaultVisibility: BoardVisibility.community,
    );
    if (created != null) {
      setState(() => _loading = true);
      await _load();
    }
  }

  Widget _row(Board b) {
    final pub = b.isPublished;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _boardThumb(b),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AuthColors.ink,
                  ),
                ),
                Row(
                  children: [
                    Icon(visibilityIcon(b.visibility), size: 12, color: AuthColors.muted),
                    const SizedBox(width: 4),
                    Text(
                      '${visibilityLabel(b.visibility)} · ${b.pinCount} pins',
                      style: const TextStyle(fontSize: 12.5, color: AuthColors.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _toggle(b),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: pub ? AuthColors.ink : Colors.white.withValues(alpha: 0.8),
                border: Border.all(
                  color: pub ? AuthColors.ink : AuthColors.ink.withValues(alpha: 0.15),
                ),
              ),
              child: _busyId == b.id
                  ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: pub ? Colors.white : AuthColors.ink,
                ),
              )
                  : Text(
                pub ? 'Published' : 'Publish',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: pub ? Colors.white : AuthColors.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: GlassPanel(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: OutfitSheetHandle()),
                const SizedBox(height: 16),
                const Text(
                  'Publish a board',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AuthColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Published boards appear in the Community feed. Boards need at least one pin to show up.',
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: AuthColors.muted),
                ),
                const SizedBox(height: 12),
                GlassOptionTile(
                  icon: Icons.add_rounded,
                  title: 'Create a new board',
                  onTap: _create,
                ),
                const SizedBox(height: 8),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator(color: AuthColors.ink)),
                  )
                else if (_boards.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'You have no boards yet.',
                      style: TextStyle(color: AuthColors.muted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: _boards.map(_row).toList(),
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      style: const TextStyle(fontSize: 12.5, color: AuthColors.error),
                    ),
                  ),
                const SizedBox(height: 14),
                AuthPrimaryButton(
                  label: 'Done',
                  loading: false,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}