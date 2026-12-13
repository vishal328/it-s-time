import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/goals/goal.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';

enum AgendaKind { task, alarm, reminder, goal }

/// Pill on a block: "High", "Alarm" or "Goal".
enum AgendaTag { high, alarm, goal }

/// Block colours from the plan's table.
abstract final class AgendaColors {
  static const high = Color(0xFFDC2626);
  static const medium = Color(0xFF8B5CF6);
  static const low = Color(0xFF22C55E);
  static const alarm = Color(0xFF2563EB);
  static const reminder = Color(0xFF38BDF8);
  static const goal = Color(0xFFF97316);

  /// Priority dots on New task (Medium is orange there).
  static const priorityMedium = Color(0xFFF97316);

  static Color forPriority(TaskPriority p) => switch (p) {
    TaskPriority.high => high,
    TaskPriority.medium => medium,
    TaskPriority.low => low,
  };
}

/// One block on the day timeline.
@immutable
class AgendaItem {
  const AgendaItem({
    required this.kind,
    required this.id,
    required this.start,
    required this.end,
    required this.title,
    required this.color,
    this.done = false,
    this.tag,
    this.stepsDone = 0,
    this.stepsTotal = 0,
    this.showRange = true,
  });

  final AgendaKind kind;

  /// Id of the task, reminder, alarm or goal it comes from.
  final String id;
  final DateTime start;
  final DateTime end;
  final String title;
  final Color color;
  final bool done;
  final AgendaTag? tag;
  final int stepsDone;
  final int stepsTotal;

  /// "4:00 to 5:30 PM"; false shows just the start ("6:30 PM").
  final bool showRange;

  /// Alarms are display only.
  bool get toggleable => kind != AgendaKind.alarm;

  @override
  bool operator ==(Object other) =>
      other is AgendaItem &&
      other.kind == kind &&
      other.id == id &&
      other.start == start &&
      other.end == end &&
      other.title == title &&
      other.color == color &&
      other.done == done &&
      other.tag == tag &&
      other.stepsDone == stepsDone &&
      other.stepsTotal == stepsTotal &&
      other.showRange == showRange;

  @override
  int get hashCode => Object.hash(
    kind,
    id,
    start,
    end,
    title,
    color,
    done,
    tag,
    stepsDone,
    stepsTotal,
    showRange,
  );
}

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

AgendaItem taskItem(PlannerTask t) => AgendaItem(
  kind: AgendaKind.task,
  id: t.id,
  start: t.start!,
  end: t.end!,
  title: t.title,
  color: AgendaColors.forPriority(t.priority),
  done: t.done,
  tag: t.priority == TaskPriority.high ? AgendaTag.high : null,
  stepsDone: t.stepsDone,
  stepsTotal: t.steps.length,
);

/// A reminder's time on [day], if it rings that day. Repeating reminders
/// are shown from today on (their past days aren't stored).
DateTime? reminderOccurrenceOn(Reminder r, DateTime day, DateTime now) {
  if (!r.repeats) return sameDay(r.at, day) ? r.at : null;
  if (dayOf(day).isBefore(dayOf(now))) return null;
  if (r.repeat == ReminderRepeat.weekly && r.at.weekday != day.weekday) {
    return null;
  }
  return DateTime(day.year, day.month, day.day, r.at.hour, r.at.minute);
}

/// A repeating reminder's occurrence is done once "Mark done" has moved
/// its stored time past it.
bool reminderOccurrenceDone(Reminder r, DateTime occurrence) =>
    r.repeats ? r.at.isAfter(occurrence) : r.done;

const reminderBlock = Duration(minutes: 15);
const alarmBlock = Duration(minutes: 45);

AgendaItem reminderItem(Reminder r, DateTime occurrence) => AgendaItem(
  kind: AgendaKind.reminder,
  id: r.id,
  start: occurrence,
  end: occurrence.add(reminderBlock),
  title: r.title,
  color: AgendaColors.reminder,
  done: reminderOccurrenceDone(r, occurrence),
  showRange: false,
);

/// A goal's session on [day]: goals with a "Remind me" time, on the days
/// they're planned (every day for weekly targets), one hour long.
List<AgendaItem> goalSessionItems(
  Iterable<Goal> goals,
  Iterable<GoalCheckIn> checkIns,
  DateTime day,
) => [
  for (final g in goals)
    if (g.remindOn(day) case final start?)
      if (g.type == GoalType.weeklyTarget || g.plannedOn(day))
        AgendaItem(
          kind: AgendaKind.goal,
          id: g.id,
          start: start,
          end: start.add(goalSession),
          title: g.title,
          color: AgendaColors.goal,
          done: GoalLog(g, checkIns).doneOn(day),
          tag: AgendaTag.goal,
        ),
];

const goalSession = Duration(hours: 1);

/// Everything on [day], sorted by start: scheduled tasks, reminders and
/// [extras] (goal sessions, and alarms once that feature exists). A goal's
/// own reminders are left out: its goal block stands for them.
List<AgendaItem> buildAgenda({
  required DateTime day,
  required DateTime now,
  required Iterable<PlannerTask> tasks,
  required Iterable<Reminder> reminders,
  Iterable<AgendaItem> extras = const [],
}) {
  final items = <AgendaItem>[
    for (final t in tasks)
      if (t.start != null && sameDay(t.start!, day)) taskItem(t),
    for (final r in reminders)
      if (r.goalId == null)
        if (reminderOccurrenceOn(r, day, now) case final at?)
          reminderItem(r, at),
    ...extras.where((e) => sameDay(e.start, day)),
  ];
  items.sort((a, b) {
    final byStart = a.start.compareTo(b.start);
    return byStart != 0 ? byStart : a.kind.index.compareTo(b.kind.index);
  });
  return items;
}

/// Unscheduled tasks, oldest first.
List<PlannerTask> unscheduledTasks(Iterable<PlannerTask> tasks) =>
    tasks.where((t) => t.start == null && !t.done).toList();

/// Alarm blocks on a day. Empty until the Alarms feature exists; it
/// overrides this to add its blocks.
final agendaExtrasProvider = Provider.family<List<AgendaItem>, DateTime>(
  (ref, day) => const [],
);

/// The agenda for [day] (a date with no time).
final agendaProvider = Provider.family<List<AgendaItem>, DateTime>((ref, day) {
  final goals = ref.watch(goalsProvider);
  return buildAgenda(
    day: day,
    // Watching the lists keeps it fresh; "now" only decides which
    // repeating reminders show, so the time of the last change is enough.
    now: AppUtils.now(),
    tasks: ref.watch(tasksProvider),
    reminders: ref.watch(remindersProvider),
    extras: [
      ...goalSessionItems(goals.active, goals.checkIns, day),
      ...ref.watch(agendaExtrasProvider(day)),
    ],
  );
});

/// Day timeline geometry: one hour is 46 px.
abstract final class Timeline {
  static const hourHeight = 46.0;
  static const labelWidth = 46.0;
  static const blockLeft = 56.0;
  static const nowLeft = 50.0;
  static const minBlock = 30.0;

  /// Blocks shorter than this put everything on one centred line.
  static const compactBelow = 44.0;

  /// Hours shown: from the earliest item's hour to the hour the last one
  /// ends in (+1 when it ends on the hour is not needed: "10 PM" closes a
  /// 9:30 to 10:15 block). Today also includes the current hour. An
  /// empty day shows 8 AM to 8 PM.
  static (int, int) range(List<AgendaItem> items, {DateTime? now}) {
    if (items.isEmpty && now == null) return (8, 20);
    var first = 24, last = 0;
    for (final i in items) {
      first = math.min(first, i.start.hour);
      final endHour = sameDay(i.end, i.start) ? i.end.hour : 24;
      last = math.max(last, math.max(endHour, i.start.hour + 1));
    }
    if (now != null) {
      first = math.min(first, now.hour);
      last = math.max(last, now.hour + 1);
    }
    if (items.isEmpty) {
      first = math.min(8, first);
      last = math.max(20, last);
    }
    return (first, math.min(last, 24));
  }

  /// Stack height for the hours [first]..[last]: the last label row is
  /// half an hour tall.
  static double height(int first, int last) =>
      (last - first) * hourHeight + hourHeight / 2;

  static double offsetOf(DateTime t, int firstHour) =>
      ((t.hour - firstHour) * 60 + t.minute) / 60 * hourHeight;

  static double blockTop(DateTime start, int firstHour) =>
      offsetOf(start, firstHour) + 2;

  static double blockHeight(Duration d) =>
      math.max(d.inMinutes / 60 * hourHeight - 4, minBlock);
}

/// Column of each item and how many columns its overlap group has, for
/// items sorted by start. Items overlap when their times do.
List<({int column, int columns})> overlapColumns(List<AgendaItem> items) {
  final result = List.filled(items.length, (column: 0, columns: 1));
  var groupStart = 0;
  var groupEnd = DateTime.fromMillisecondsSinceEpoch(0);
  final colEnds = <DateTime>[];

  void closeGroup(int endIndex) {
    for (var k = groupStart; k < endIndex; k++) {
      result[k] = (column: result[k].column, columns: colEnds.length);
    }
  }

  for (var i = 0; i < items.length; i++) {
    final it = items[i];
    if (i > 0 && !it.start.isBefore(groupEnd)) {
      closeGroup(i);
      groupStart = i;
      colEnds.clear();
    }
    var col = colEnds.indexWhere((end) => !it.start.isBefore(end));
    if (col < 0) {
      col = colEnds.length;
      colEnds.add(it.end);
    } else {
      colEnds[col] = it.end;
    }
    result[i] = (column: col, columns: 1);
    if (it.end.isAfter(groupEnd) || i == groupStart) groupEnd = it.end;
  }
  closeGroup(items.length);
  return result;
}
