import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/utils/safe_json.dart';
import 'package:its_time/services/telemetry/analytics.dart';

/// Notes, kept on the phone as JSON in shared preferences.
final notesProvider = NotifierProvider<NoteRepository, List<Note>>(
  NoteRepository.new,
);

class NoteRepository extends Notifier<List<Note>> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  List<Note> build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(AppPrefKeys.notes);
    if (raw == null) return const [];
    return decodeList(raw, Note.fromJson);
  }

  Note? byId(String id) {
    for (final n in state) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// A new note, not stored until [save] is called with text in it.
  Note draft() {
    final now = AppUtils.now();
    return Note(
      id: now.microsecondsSinceEpoch.toString(),
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Adds or replaces [note].
  Future<void> save(Note note) async {
    final i = state.indexWhere((n) => n.id == note.id);
    if (i < 0 && !_restoring) Analytics.noteCreated();
    state = i < 0
        ? [...state, note]
        : [...state.sublist(0, i), note, ...state.sublist(i + 1)];
    await _persist();
  }

  Future<void> delete(String id) async {
    if (byId(id) != null) Analytics.noteDeleted();
    state = [...state.where((n) => n.id != id)];
    await _persist();
  }

  /// Puts a deleted note back (Undo).
  Future<void> restore(Note note) async {
    _restoring = true;
    try {
      await save(note);
    } finally {
      _restoring = false;
    }
  }

  bool _restoring = false;

  Future<void> togglePin(String id) async {
    final n = byId(id);
    if (n == null) return;
    Analytics.notePinned(pinned: !n.pinned);
    await save(n.copyWith(pinned: !n.pinned));
  }

  Future<void> setColor(String id, NoteColor color) async {
    final n = byId(id);
    if (n != null) await save(n.copyWith(color: color));
  }

  Future<void> _persist() => _prefs.setString(
    AppPrefKeys.notes,
    jsonEncode([for (final n in state) n.toJson()]),
  );
}
