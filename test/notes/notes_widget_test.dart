import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/modules/notes/note_editor_screen.dart';
import 'package:its_time/modules/notes/note_repository.dart';
import 'package:its_time/modules/notes/notes_list_screen.dart';
import 'package:its_time/services/profile_service.dart';

import '../test_helpers.dart';
import 'sample_notes.dart';

/// Home with a button that opens Notes, so Back has somewhere to go.
class _Host extends StatelessWidget {
  const _Host();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NotesListScreen()),
        ),
        child: const Text('open'),
      ),
    ),
  );
}

Future<ProviderContainer> openNotes(
  WidgetTester tester, {
  List<Note>? notes,
}) async {
  await setPhoneSize(tester);
  final c = await pumpScreen(
    tester,
    const _Host(),
    prefs: {'locale': 'en', if (notes != null) 'notes': notesJson(notes)},
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return c;
}

Finder card(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(NoteCard));

void main() {
  testWidgets('list shows header, count, chips and the six notes', (
    tester,
  ) async {
    await openNotes(tester, notes: sampleNotes);
    expect(find.text('Notes'), findsWidgets);
    expect(find.text('6 notes'), findsOneWidget);
    expect(find.text('Search notes'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Pinned'), findsOneWidget);
    expect(find.byType(NoteCard), findsNWidgets(6));
    expect(find.text('Thu 3 Dec'), findsOneWidget);
    expect(find.bySemanticsLabel('Pinned'), findsWidgets);
  });

  testWidgets('empty state and New note', (tester) async {
    await openNotes(tester);
    expect(find.text('No notes yet'), findsOneWidget);
    expect(find.text('Jot down lists, ideas and plans.'), findsOneWidget);
    expect(find.text('0 notes'), findsOneWidget);
    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
  });

  testWidgets('search filters live; no match message', (tester) async {
    await openNotes(tester, notes: sampleNotes);
    await tester.enterText(find.byType(TextField), 'tyres');
    await tester.pump();
    expect(find.byType(NoteCard), findsOneWidget);
    expect(find.text('Car service'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('No notes match "zzz"'), findsOneWidget);
  });

  testWidgets('Pinned chip shows only pinned notes', (tester) async {
    await openNotes(tester, notes: sampleNotes);
    await tester.tap(find.text('Pinned'));
    await tester.pump();
    expect(find.byType(NoteCard), findsNWidgets(2));
  });

  testWidgets('Pinned chip with no pinned notes', (tester) async {
    await openNotes(tester, notes: [sampleNotes[2]]);
    await tester.tap(find.text('Pinned'));
    await tester.pump();
    expect(
      find.text('No pinned notes. Long-press a note to pin it.'),
      findsOneWidget,
    );
  });

  testWidgets('long-press: pin, colour and delete with Undo', (tester) async {
    final c = await openNotes(tester, notes: sampleNotes);
    Note note(String id) => c.read(notesProvider.notifier).byId(id)!;

    await tester.longPress(card('Meeting notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin'));
    await tester.pumpAndSettle();
    expect(note('meeting').pinned, isTrue);

    await tester.longPress(card('Meeting notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blue'));
    await tester.pumpAndSettle();
    expect(note('meeting').color, NoteColor.blue);

    await tester.longPress(card('Meeting notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(c.read(notesProvider).length, 5);
    expect(find.text('Note deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(c.read(notesProvider).length, 6);
    expect(find.text('Meeting notes'), findsOneWidget);
  });

  testWidgets('editor autosaves 600 ms after the last key', (tester) async {
    final c = await openNotes(tester, notes: sampleNotes);
    await tester.tap(find.text('Books to read'));
    await tester.pumpAndSettle();
    expect(find.text('Saved automatically'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Atomic Habits');
    await tester.pump();
    expect(find.text('Saving…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      c.read(notesProvider.notifier).byId('books')!.body,
      isNot('Atomic Habits'),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(c.read(notesProvider.notifier).byId('books')!.body, 'Atomic Habits');
    expect(find.text('Saved automatically'), findsOneWidget);
    expect(
      c.read(sharedPreferencesProvider).getString('notes'),
      contains('Atomic Habits'),
    );
  });

  testWidgets('editor saves on Back without waiting', (tester) async {
    final c = await openNotes(tester, notes: sampleNotes);
    await tester.tap(find.text('Books to read'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Reading list');
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(NotesListScreen), findsOneWidget);
    expect(find.text('Reading list'), findsOneWidget);
    expect(c.read(notesProvider.notifier).byId('books')!.title, 'Reading list');
  });

  testWidgets('empty new note is discarded on Back', (tester) async {
    final c = await openNotes(tester, notes: sampleNotes);
    await tester.tap(find.bySemanticsLabel('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'x');
    await tester.pump(const Duration(seconds: 1));
    expect(c.read(notesProvider).length, 7);
    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(c.read(notesProvider).length, 6);

    await tester.tap(find.bySemanticsLabel('New note'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(c.read(notesProvider).length, 6);
  });

  testWidgets('new note with text is kept, untitled shows its first line', (
    tester,
  ) async {
    final c = await openNotes(tester, notes: sampleNotes);
    await tester.tap(find.bySemanticsLabel('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Call the plumber\nTue',
    );
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(c.read(notesProvider).length, 7);
    expect(find.text('Call the plumber'), findsOneWidget);
    expect(find.text('7 notes'), findsOneWidget);
  });

  testWidgets('editor pin and delete; Undo restores the note', (tester) async {
    final c = await openNotes(tester, notes: sampleNotes);
    await tester.tap(find.text('Books to read'));
    await tester.pumpAndSettle();
    expect(find.text('Edited 28 Nov, 10:00 AM'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Pin'));
    await tester.pump();
    expect(find.text('Edited 28 Nov, 10:00 AM · Pinned'), findsOneWidget);
    expect(find.bySemanticsLabel('Unpin'), findsOneWidget);
    expect(c.read(notesProvider.notifier).byId('books')!.pinned, isTrue);

    await tester.tap(find.bySemanticsLabel('Delete note'));
    await tester.pumpAndSettle();
    expect(find.byType(NotesListScreen), findsOneWidget);
    expect(find.text('Books to read'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Books to read'), findsOneWidget);
    expect(c.read(notesProvider.notifier).byId('books')!.pinned, isTrue);
  });

  testWidgets('editor saves when the app goes to the background', (
    tester,
  ) async {
    final c = await openNotes(tester, notes: sampleNotes);
    await tester.tap(find.text('Books to read'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Paused');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(c.read(notesProvider.notifier).byId('books')!.title, 'Paused');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Notes tab on Home opens Notes; drawer shows the count', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      const HomeScreen(),
      prefs: {'locale': 'en', 'notes': notesJson(sampleNotes)},
    );
    await tester.tap(find.bySemanticsLabel('Menu').first);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Notes, 6'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Notes, 6'));
    await tester.pumpAndSettle();
    expect(find.byType(NotesListScreen), findsOneWidget);
  });
}
