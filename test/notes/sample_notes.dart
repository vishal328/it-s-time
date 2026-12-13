import 'dart:convert';

import 'package:its_time/modules/notes/note.dart';

/// The design's six notes, relative to the test clock (Sat 5 Dec 2026).
final sampleNotes = <Note>[
  Note(
    id: 'groceries',
    title: 'Groceries',
    body: 'Milk, eggs, bread\nCoffee beans\nTomatoes, onions\nBasmati rice, 5 kg\nDish soap',
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 5, 9, 12),
    pinned: true,
    color: NoteColor.blue,
  ),
  Note(
    id: 'goa',
    title: 'Trip to Goa',
    body: 'Book train tickets for 14 Jan. Check homestays near Palolem.',
    createdAt: DateTime(2026, 11, 20),
    updatedAt: DateTime(2026, 12, 4, 18),
    pinned: true,
  ),
  Note(
    id: 'gift',
    title: 'Gift ideas for Riya',
    body: 'Sketchbook, watercolour set, a plant',
    createdAt: DateTime(2026, 12, 3),
    updatedAt: DateTime(2026, 12, 3, 12),
  ),
  Note(
    id: 'meeting',
    title: 'Meeting notes',
    body: 'Launch moved to next Friday. Share designs by Wednesday.',
    createdAt: DateTime(2026, 12, 2),
    updatedAt: DateTime(2026, 12, 2, 15),
  ),
  Note(
    id: 'books',
    title: 'Books to read',
    body: 'Atomic Habits\nThe Alchemist',
    createdAt: DateTime(2026, 11, 28),
    updatedAt: DateTime(2026, 11, 28, 10),
  ),
  Note(
    id: 'car',
    title: 'Car service',
    body: 'Due at 20,000 km. Ask about tyres.',
    createdAt: DateTime(2026, 11, 25),
    updatedAt: DateTime(2026, 11, 25, 10),
    color: NoteColor.blue,
  ),
];

String notesJson(List<Note> notes) =>
    jsonEncode([for (final n in notes) n.toJson()]);
