import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/utils/locale_formats.dart';

import 'sample_notes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
  });

  test('pinned first, then newest edit first', () {
    final sorted = sortNotes(sampleNotes.reversed);
    expect(sorted.map((n) => n.id), [
      'groceries',
      'goa',
      'gift',
      'meeting',
      'books',
      'car',
    ]);
  });

  test('columns: left 0, 2, 4; right 1, 3, 5 (as in the design)', () {
    final (left, right) = splitColumns(sortNotes(sampleNotes));
    expect(left.map((n) => n.title), [
      'Groceries',
      'Gift ideas for Riya',
      'Books to read',
    ]);
    expect(right.map((n) => n.title), [
      'Trip to Goa',
      'Meeting notes',
      'Car service',
    ]);
    final (l1, r1) = splitColumns([1]);
    expect(l1, [1]);
    expect(r1, isEmpty);
  });

  test('untitled note shows its first body line as the title', () {
    final n = Note(
      id: '1',
      body: '\n  Call the plumber\nTuesday 10 am',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    expect(n.displayTitle, 'Call the plumber');
    expect(n.preview, 'Tuesday 10 am');
    expect(n.isEmpty, isFalse);
    expect(
      Note(
        id: '2',
        title: ' ',
        body: '\n',
        createdAt: n.createdAt,
        updatedAt: n.updatedAt,
      ).isEmpty,
      isTrue,
    );
  });

  test('search matches title or body, case ignored', () {
    final n = sampleNotes.first;
    expect(n.matches('COFFEE'), isTrue);
    expect(n.matches('grocer'), isTrue);
    expect(n.matches('goa'), isFalse);
    expect(n.matches('  '), isTrue);
  });

  test('old JSON without a colour loads as plain', () {
    final n = Note.fromJson({
      'id': 'x',
      'title': 'Old',
      'body': '',
      'createdAt': '2026-01-01T00:00:00.000',
      'updatedAt': '2026-01-01T00:00:00.000',
      'pinned': true,
    });
    expect(n.color, NoteColor.plain);
    expect(Note.fromJson(sampleNotes.first.toJson()), sampleNotes.first);
  });

  group('card dates', () {
    final l = lookupAppLocalizations(const Locale('en'));
    String label(DateTime d, DateTime now) =>
        LocaleFormats.noteDate(l, 'en', d, now: now);
    final now = DateTime(2026, 12, 5, 19, 30);

    test('design dates', () {
      expect(label(DateTime(2026, 12, 5, 9, 12), now), 'Today');
      expect(label(DateTime(2026, 12, 4, 18), now), 'Yesterday');
      expect(label(DateTime(2026, 12, 3, 12), now), 'Thu 3 Dec');
      expect(label(DateTime(2026, 12, 2, 15), now), 'Wed 2 Dec');
      expect(label(DateTime(2026, 11, 28), now), '28 Nov');
      expect(label(DateTime(2026, 11, 25), now), '25 Nov');
    });

    test('around midnight', () {
      final justAfter = DateTime(2026, 12, 6, 0, 0, 30);
      expect(label(DateTime(2026, 12, 5, 23, 59, 59), justAfter), 'Yesterday');
      expect(label(DateTime(2026, 12, 6, 0, 0, 1), justAfter), 'Today');
    });

    test('around New Year: year added when not this year', () {
      final newYear = DateTime(2027, 1, 1, 0, 5);
      expect(label(DateTime(2026, 12, 31, 23, 50), newYear), 'Yesterday');
      expect(label(DateTime(2026, 12, 28), newYear), 'Mon 28 Dec');
      expect(label(DateTime(2026, 12, 20), newYear), '20 Dec 2026');
    });

    test('other languages', () {
      final de = lookupAppLocalizations(const Locale('de'));
      expect(
        LocaleFormats.noteDate(de, 'de', DateTime(2026, 12, 5), now: now),
        'Heute',
      );
      expect(
        LocaleFormats.noteDate(de, 'de', DateTime(2026, 11, 28), now: now),
        isNot(contains('Nov.,')),
      );
    });
  });
}
