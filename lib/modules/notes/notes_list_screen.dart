import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/modules/notes/note_editor_screen.dart';
import 'package:its_time/modules/notes/note_repository.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

enum _Filter { all, pinned }

/// Design "NotesList": search, All/Pinned chips and a two-column grid.
class NotesListScreen extends ConsumerStatefulWidget {
  const NotesListScreen({super.key});

  @override
  ConsumerState<NotesListScreen> createState() => _NotesListScreenState();
}

class _NotesListScreenState extends ConsumerState<NotesListScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _query = '';
  _Filter _filter = _Filter.all;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openEditor([String? id]) async {
    final deleted = await Navigator.of(context)
        .push<Note>(appRoute(NoteEditorScreen(noteId: id)));
    if (deleted != null && mounted) _showUndo(deleted);
  }

  Future<void> _delete(Note note) async {
    await ref.read(notesProvider.notifier).delete(note.id);
    if (mounted) _showUndo(note);
  }

  void _showUndo(Note note) {
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.noteDeleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => ref.read(notesProvider.notifier).restore(note),
          ),
        ),
      );
  }

  Future<void> _showMenu(Note note) async {
    final action = await showNoteMenu(context, note);
    final repo = ref.read(notesProvider.notifier);
    switch (action) {
      case NoteMenuAction.pin:
        await repo.togglePin(note.id);
      case NoteMenuAction.color:
        await repo.setColor(
          note.id,
          note.color == NoteColor.blue ? NoteColor.plain : NoteColor.blue,
        );
      case NoteMenuAction.delete:
        await _delete(note);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final all = ref.watch(notesProvider);
    final visible = sortNotes(
      all.where(
        (n) => n.matches(_query) && (_filter == _Filter.all || n.pinned),
      ),
    );

    final bottom = 96 + MediaQuery.paddingOf(context).bottom;
    final List<Widget> slivers;
    if (all.isEmpty) {
      slivers = [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottom),
          sliver: SliverToBoxAdapter(child: _EmptyNotes(onNew: _openEditor)),
        ),
      ];
    } else {
      final header = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSearchField(
            controller: _search,
            hint: l10n.searchNotes,
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppChip(
                label: l10n.filterAll,
                selected: _filter == _Filter.all,
                onTap: () => setState(() => _filter = _Filter.all),
              ),
              AppChip(
                label: l10n.pinned,
                icon: 'pinned',
                selected: _filter == _Filter.pinned,
                onTap: () => setState(() => _filter = _Filter.pinned),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                _query.trim().isNotEmpty
                    ? l10n.noNotesMatch(_query.trim())
                    : l10n.noPinnedNotes,
                textAlign: TextAlign.center,
                style: ts(14, FontWeight.w400, t.muted),
              ),
            ),
        ],
      );
      slivers = [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverToBoxAdapter(child: header),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
          sliver: visible.isEmpty
              ? const SliverToBoxAdapter(child: SizedBox.shrink())
              : _NotesGrid(
                  notes: visible,
                  onTap: (n) => _openEditor(n.id),
                  onLongPress: _showMenu,
                ),
        ),
      ];
    }

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        extendBody: true,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.notes,
              subtitle: l10n.notesCount(all.length),
              onBack: () => AppTabBar.leaveTab(context),
              onMenu: AppTabBar.menuOf(context),
              trailing: HeaderIconButton(
                icon: 'edit',
                label: l10n.newNote,
                primary: true,
                onTap: _openEditor,
              ),
            ),
            Expanded(
              child: CustomScrollView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: slivers,
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppTabBar(
          active: AppTab.notes,
          onReselect: () => scrollToTop(_scroll),
          onNewNote: _openEditor,
        ),
      ),
    );
  }
}

/// Two columns, gap 10 both ways, aligned to the top. Each column is a
/// lazy list: only the cards on screen are built, however many notes.
class _NotesGrid extends StatelessWidget {
  const _NotesGrid({
    required this.notes,
    required this.onTap,
    required this.onLongPress,
  });

  final List<Note> notes;
  final ValueChanged<Note> onTap;
  final ValueChanged<Note> onLongPress;

  @override
  Widget build(BuildContext context) {
    final (left, right) = splitColumns(notes);
    Widget column(List<Note> items, EdgeInsets gap) => SliverCrossAxisExpanded(
      flex: 1,
      sliver: SliverPadding(
        padding: gap,
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => NoteCard(
            key: ValueKey(items[i].id),
            note: items[i],
            onTap: () => onTap(items[i]),
            onLongPress: () => onLongPress(items[i]),
          ),
        ),
      ),
    );
    return SliverCrossAxisGroup(
      slivers: [
        column(left, const EdgeInsets.only(right: 5)),
        column(right, const EdgeInsets.only(left: 5)),
      ],
    );
  }
}

/// Radius 18, padding 14, gap 6: title (+ pin), body (3 lines), date.
/// Plain: surface with a 1px border. Blue: tint, no visible border.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onLongPress,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final blue = note.color == NoteColor.blue;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: blue ? Colors.transparent : t.border),
    );
    final preview = note.preview;
    final date = LocaleFormats.noteDate(
      l10n,
      Localizations.localeOf(context).languageCode,
      note.updatedAt,
    );
    return Material(
      color: blue ? t.tint : t.surface,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        customBorder: shape,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      note.displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(15, FontWeight.w800, t.text),
                    ),
                  ),
                  if (note.pinned) ...[
                    const SizedBox(width: 6),
                    AppIcon(
                      'pinned',
                      size: 15,
                      color: t.tintText,
                      semanticLabel: l10n.pinned,
                    ),
                  ],
                ],
              ),
              if (preview.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  preview,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: ts(13, FontWeight.w400, t.muted, height: 1.45),
                ),
              ],
              const SizedBox(height: 6),
              Text(date, style: ts(12, FontWeight.w600, t.faint)),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyNotes extends StatelessWidget {
  const _EmptyNotes({required this.onNew});

  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: Column(
        children: [
          const IconTile(icon: 'note', size: 64, radius: 20),
          const SizedBox(height: 16),
          Text(
            l10n.noNotesYet,
            textAlign: TextAlign.center,
            style: ts(18, FontWeight.w700, t.text),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.noNotesBody,
            textAlign: TextAlign.center,
            style: ts(14, FontWeight.w400, t.muted),
          ),
          const SizedBox(height: 20),
          AppButton.primary(
            label: l10n.newNote,
            leadingIcon: 'plus',
            expand: false,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            onTap: onNew,
          ),
        ],
      ),
    );
  }
}

enum NoteMenuAction { pin, color, delete }

/// Long-press menu: Pin/Unpin, Blue/Plain, Delete.
Future<NoteMenuAction?> showNoteMenu(BuildContext context, Note note) {
  final t = context.tokens;
  return showModalBottomSheet<NoteMenuAction>(
    context: context,
    backgroundColor: t.surface,
    barrierColor: t.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      final l10n = context.l10n;
      Widget row(
        String icon,
        String label,
        NoteMenuAction a, {
        bool danger = false,
      }) => InkWell(
        onTap: () => Navigator.pop(context, a),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              IconTile(
                icon: icon,
                size: 44,
                radius: 14,
                background: danger ? t.dangerTint : null,
                iconColor: danger ? t.danger : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: ts(16, FontWeight.w700, danger ? t.danger : t.text),
                ),
              ),
            ],
          ),
        ),
      );
      return Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: t.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 10),
            row(
              'pinned',
              note.pinned ? l10n.unpin : l10n.pin,
              NoteMenuAction.pin,
            ),
            row(
              'drop',
              note.color == NoteColor.blue ? l10n.colorPlain : l10n.colorBlue,
              NoteMenuAction.color,
            ),
            row('trash', l10n.delete, NoteMenuAction.delete, danger: true),
          ],
        ),
      );
    },
  );
}
