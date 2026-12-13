import 'package:flutter/foundation.dart';

enum ReminderRepeat { once, daily, weekly }

/// One reminder. [at] is when it next rings: for a repeating reminder the
/// next occurrence comes from [nextOccurrence], so an old [at] still works.
@immutable
class Reminder {
  const Reminder({
    required this.id,
    required this.notificationId,
    required this.title,
    this.details = '',
    required this.at,
    this.repeat = ReminderRepeat.once,
    this.done = false,
    this.completedAt,
    this.goalId,
  });

  final String id;

  /// Id of the OS notification (see `NotificationIds`).
  final int notificationId;
  final String title;
  final String details;
  final DateTime at;
  final ReminderRepeat repeat;

  /// Only one-off reminders are ever done; repeating ones stay active.
  final bool done;
  final DateTime? completedAt;

  /// Set on the reminders a goal keeps in step with its "Remind me".
  final String? goalId;

  bool get repeats => repeat != ReminderRepeat.once;

  /// When it rings next, at or after [now]. A one-off returns [at], even
  /// when that has passed (it is then overdue).
  DateTime nextOccurrence(DateTime now) {
    if (!repeats || !at.isBefore(now)) return at;
    final step = repeat == ReminderRepeat.daily ? 1 : 7;
    var next = at;
    // Step by calendar days (not 24 h) so daylight-saving changes keep the
    // wall-clock time.
    while (next.isBefore(now)) {
      next = DateTime(
        next.year,
        next.month,
        next.day + step,
        next.hour,
        next.minute,
      );
    }
    return next;
  }

  bool isOverdue(DateTime now) => !done && !repeats && at.isBefore(now);

  Reminder copyWith({
    String? title,
    String? details,
    DateTime? at,
    ReminderRepeat? repeat,
    bool? done,
    DateTime? Function()? completedAt,
  }) => Reminder(
    id: id,
    notificationId: notificationId,
    title: title ?? this.title,
    details: details ?? this.details,
    at: at ?? this.at,
    repeat: repeat ?? this.repeat,
    done: done ?? this.done,
    completedAt: completedAt != null ? completedAt() : this.completedAt,
    goalId: goalId,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nid': notificationId,
    'title': title,
    'details': details,
    'at': at.toIso8601String(),
    'repeat': repeat.name,
    'done': done,
    if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
    if (goalId != null) 'goalId': goalId,
  };

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
    id: j['id'] as String,
    notificationId: j['nid'] as int,
    title: j['title'] as String? ?? '',
    details: j['details'] as String? ?? '',
    at: DateTime.parse(j['at'] as String),
    repeat:
        ReminderRepeat.values.asNameMap()[j['repeat']] ?? ReminderRepeat.once,
    done: j['done'] as bool? ?? false,
    completedAt: j['completedAt'] == null
        ? null
        : DateTime.parse(j['completedAt'] as String),
    goalId: j['goalId'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.notificationId == notificationId &&
      other.title == title &&
      other.details == details &&
      other.at == at &&
      other.repeat == repeat &&
      other.done == done &&
      other.completedAt == completedAt &&
      other.goalId == goalId;

  @override
  int get hashCode => Object.hash(
    id,
    notificationId,
    title,
    details,
    at,
    repeat,
    done,
    completedAt,
    goalId,
  );
}

enum ReminderGroup { overdue, today, tomorrow, later }

/// Upcoming list: not-done reminders by group (Overdue, Today, Tomorrow,
/// Later), each sorted by next occurrence. Empty groups are left out.
/// Repeating reminders are never overdue: they move to their next time.
List<(ReminderGroup, List<Reminder>)> groupUpcoming(
  Iterable<Reminder> reminders,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final dayAfter = DateTime(now.year, now.month, now.day + 2);
  final groups = {for (final g in ReminderGroup.values) g: <Reminder>[]};
  for (final r in reminders) {
    if (r.done) continue;
    final next = r.nextOccurrence(now);
    final group = r.isOverdue(now)
        ? ReminderGroup.overdue
        : next.isBefore(tomorrow) && !next.isBefore(today)
        ? ReminderGroup.today
        : next.isBefore(dayAfter)
        ? ReminderGroup.tomorrow
        : ReminderGroup.later;
    groups[group]!.add(r);
  }
  return [
    for (final g in ReminderGroup.values)
      if (groups[g]!.isNotEmpty)
        (
          g,
          groups[g]!..sort(
            (a, b) => a.nextOccurrence(now).compareTo(b.nextOccurrence(now)),
          ),
        ),
  ];
}

/// Done list: newest first.
List<Reminder> doneReminders(Iterable<Reminder> reminders) =>
    reminders.where((r) => r.done).toList()..sort(
      (a, b) => (b.completedAt ?? b.at).compareTo(a.completedAt ?? a.at),
    );

/// Count in the header and on the drawer row.
int upcomingCount(Iterable<Reminder> reminders) =>
    reminders.where((r) => !r.done).length;

/// Default time for a new reminder: the next full hour.
DateTime nextFullHour(DateTime now) =>
    DateTime(now.year, now.month, now.day, now.hour + 1);
