import 'package:flutter/foundation.dart';

/// The two tones in the design: plain surface and tint (light blue).
enum NoteColor { plain, blue }

@immutable
class Note {
  const Note({
    required this.id,
    this.title = '',
    this.body = '',
    required this.createdAt,
    required this.updatedAt,
    this.pinned = false,
    this.color = NoteColor.plain,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool pinned;
  final NoteColor color;

  /// Nothing typed (whitespace doesn't count).
  bool get isEmpty => title.trim().isEmpty && body.trim().isEmpty;

  /// The title, or the first non-empty body line for an untitled note.
  String get displayTitle {
    final t = title.trim();
    if (t.isNotEmpty) return t;
    return body
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => '');
  }

  /// Body under the card title; drops the line used as title when untitled.
  String get preview {
    if (title.trim().isNotEmpty) return body.trim();
    final lines = body.trim().split('\n');
    return lines.length <= 1 ? '' : lines.skip(1).join('\n').trim();
  }

  /// Search: title or body contains [query], case ignored.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) || body.toLowerCase().contains(q);
  }

  Note copyWith({
    String? title,
    String? body,
    DateTime? updatedAt,
    bool? pinned,
    NoteColor? color,
  }) => Note(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    pinned: pinned ?? this.pinned,
    color: color ?? this.color,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'pinned': pinned,
    'color': color.name,
  };

  /// Notes saved before colours existed load as plain.
  factory Note.fromJson(Map<String, dynamic> j) => Note(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    body: j['body'] as String? ?? '',
    createdAt: DateTime.parse(j['createdAt'] as String),
    updatedAt: DateTime.parse(j['updatedAt'] as String),
    pinned: j['pinned'] as bool? ?? false,
    color: NoteColor.values.firstWhere(
      (c) => c.name == j['color'],
      orElse: () => NoteColor.plain,
    ),
  );

  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.pinned == pinned &&
      other.color == color;

  @override
  int get hashCode =>
      Object.hash(id, title, body, createdAt, updatedAt, pinned, color);
}

/// Pinned first, then most recently edited.
List<Note> sortNotes(Iterable<Note> notes) => notes.toList()
  ..sort((a, b) {
    if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
    return b.updatedAt.compareTo(a.updatedAt);
  });

/// Two-column masonry: left gets items 0, 2, 4…, right gets 1, 3, 5….
(List<T>, List<T>) splitColumns<T>(List<T> items) => (
  [for (var i = 0; i < items.length; i += 2) items[i]],
  [for (var i = 1; i < items.length; i += 2) items[i]],
);
