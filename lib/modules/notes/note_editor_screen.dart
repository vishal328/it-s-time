import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/modules/notes/note_repository.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Design "NoteEditor". Saves by itself 600 ms after the last key, on Back
/// and when the app goes to the background. Pops with the deleted [Note]
/// after Delete, so the list can offer Undo.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, this.noteId});

  /// Null for a new note.
  final String? noteId;

  static const autosaveDelay = Duration(milliseconds: 600);

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen>
    with WidgetsBindingObserver {
  late Note _note;
  late final TextEditingController _title;
  late final TextEditingController _body;

  /// True once the note is in the repository.
  late bool _stored;
  Timer? _debounce;
  bool _saving = false;

  NoteRepository get _repo => ref.read(notesProvider.notifier);

  @override
  void initState() {
    super.initState();
    final existing = widget.noteId == null ? null : _repo.byId(widget.noteId!);
    _stored = existing != null;
    _note = existing ?? _repo.draft();
    _title = TextEditingController(text: _note.title);
    _body = TextEditingController(text: _note.body);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _debounce?.cancel();
      _save();
    }
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    if (!_saving) setState(() => _saving = true);
    _debounce = Timer(NoteEditorScreen.autosaveDelay, () async {
      await _save();
      if (mounted) setState(() => _saving = false);
    });
  }

  /// Stores the text if it changed. An empty new note is never stored.
  Future<void> _save() async {
    final changed = _title.text != _note.title || _body.text != _note.body;
    if (!changed && _stored) return;
    final next = _note.copyWith(
      title: _title.text,
      body: _body.text,
      updatedAt: changed ? AppUtils.now() : null,
    );
    if (next.isEmpty && !_stored) {
      _note = next;
      return;
    }
    _note = next;
    _stored = true;
    await _repo.save(next);
  }

  bool _closing = false;

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _debounce?.cancel();
    final emptyNew =
        widget.noteId == null &&
        _title.text.trim().isEmpty &&
        _body.text.trim().isEmpty;
    try {
      if (emptyNew) {
        // Typed, then cleared everything: discard.
        if (_stored) await _repo.delete(_note.id);
      } else {
        await _save();
      }
    } on Object catch (e, st) {
      // Saving failed: still leave, never trap the user here.
      AppLog.error('Note not saved', e, st);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _togglePin() async {
    setState(() => _note = _note.copyWith(pinned: !_note.pinned));
    if (_stored) await _repo.save(_note);
  }

  Future<void> _delete() async {
    if (_closing) return;
    _closing = true;
    _debounce?.cancel();
    try {
      if (_stored) await _repo.delete(_note.id);
    } on Object catch (e, st) {
      AppLog.error('Note not deleted', e, st);
    }
    if (!mounted) return;
    Navigator.of(context).pop<Note>(
      _stored ? _note.copyWith(title: _title.text, body: _body.text) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final meta = [
      if (_stored) LocaleFormats.editedLine(context, _note.updatedAt),
      if (_note.pinned) l10n.pinned,
    ].join(' · ');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: StatusBarStyle(
        child: Scaffold(
          backgroundColor: t.bg,
          body: Column(
            children: [
              ScreenHeader(
                title: l10n.note,
                onBack: _close,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HeaderIconButton(
                      icon: 'pinned',
                      label: _note.pinned ? l10n.unpin : l10n.pin,
                      onTap: _togglePin,
                    ),
                    const SizedBox(width: 8),
                    HeaderIconButton(
                      icon: 'trash',
                      label: l10n.deleteNote,
                      onTap: _delete,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  decoration: BoxDecoration(
                    color: t.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    border: Border(
                      top: BorderSide(color: t.border),
                      left: BorderSide(color: t.border),
                      right: BorderSide(color: t.border),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _field(
                                controller: _title,
                                hint: l10n.titleHint,
                                style: ts(26, FontWeight.w800, t.text),
                                hintColor: t.faint,
                                textInputAction: TextInputAction.next,
                              ),
                              if (meta.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  meta,
                                  style: ts(13, FontWeight.w400, t.muted),
                                ),
                              ],
                              const SizedBox(height: 8 + 10),
                              _field(
                                controller: _body,
                                hint: l10n.startTyping,
                                style: ts(
                                  17,
                                  FontWeight.w400,
                                  t.text,
                                  height: 1.75,
                                ),
                                hintColor: t.faint,
                                multiline: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          8,
                          20,
                          16 + 20 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: _SaveStatus(saving: _saving),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required TextStyle style,
    required Color hintColor,
    bool multiline = false,
    TextInputAction? textInputAction,
  }) => TextField(
    controller: controller,
    onChanged: _onChanged,
    style: style,
    maxLines: multiline ? null : 3,
    minLines: 1,
    keyboardType: multiline ? TextInputType.multiline : TextInputType.text,
    textInputAction: textInputAction,
    textCapitalization: TextCapitalization.sentences,
    cursorColor: context.tokens.primary,
    cursorWidth: 2,
    decoration: InputDecoration(
      isCollapsed: true,
      border: InputBorder.none,
      hintText: hint,
      hintStyle: style.copyWith(color: hintColor),
    ),
  );
}

/// Green 22 circle with a check, "Saved automatically" 14 muted; "Saving…"
/// while typing.
class _SaveStatus extends StatelessWidget {
  const _SaveStatus({required this.saving});

  final bool saving;

  static const _green = Color(0xFF22C55E);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: saving ? t.surface2 : _green,
              shape: BoxShape.circle,
            ),
            child: saving
                ? AppIcon('clock', size: 13, color: t.muted)
                : const AppIcon(
                    'check',
                    size: 13,
                    strokeWidth: 3,
                    color: AppColors.white,
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              saving ? l10n.saving : l10n.savedAutomatically,
              style: ts(14, FontWeight.w400, t.muted),
            ),
          ),
        ],
      ),
    );
  }
}
