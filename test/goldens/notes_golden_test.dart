@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/notes/note_editor_screen.dart';
import 'package:its_time/modules/notes/notes_list_screen.dart';

import '../notes/sample_notes.dart';
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// "Notes, compass and stopwatch" row: NotesList and NoteEditor with the
/// design's six notes, light and dark.
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  final screens = <String, Widget>{
    'NotesList': const NotesListScreen(),
    'NoteEditor': const NoteEditorScreen(noteId: 'groceries'),
  };
  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      final name = '${dark ? 'dark_' : ''}${e.key}';
      testWidgets(name, (tester) async {
        enableShadows();
        await setPhoneSize(tester);
        await pumpScreen(
          tester,
          e.value,
          prefs: {'locale': 'en', 'notes': notesJson(sampleNotes)},
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        );
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}
