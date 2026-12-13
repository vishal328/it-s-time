import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;

enum GoalType { dailyHabit, weeklyTarget, oneTime }

/// Tick once a day, count up to a target (glasses), or tick itself when
/// the linked alarm is stopped in time.
enum GoalKind { check, count, linkedAlarm }

/// Icons on New goal, each with its colour.
abstract final class GoalIcons {
  static const all = ['book', 'walk', 'drop', 'alarm', 'target', 'note'];

  static Color colorOf(String icon) => switch (icon) {
    'book' => const Color(0xFFF97316),
    'walk' => const Color(0xFF22C55E),
    'drop' => const Color(0xFF38BDF8),
    'alarm' => const Color(0xFF2563EB),
    'note' => const Color(0xFFEC4899),
    _ => const Color(0xFF8B5CF6),
  };
}

@immutable
class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.createdAt,
    this.type = GoalType.dailyHabit,
    this.kind = GoalKind.check,
    this.weekdays = const {1, 2, 3, 4, 5, 6, 7},
    this.target = 1,
    this.unit = '',
    this.unitOne = '',
    this.icon = 'book',
    this.remindAtMinutes,
    this.trackStreak = true,
    this.linkedAlarmId,
    this.date,
  });

  final String id;
  final String title;
  final GoalType type;
  final GoalKind kind;

  /// 1 (Monday) to 7, for daily habits and count goals.
  final Set<int> weekdays;

  /// Per day for count goals (8 glasses), per week for weekly targets (5).
  final int target;

  /// "glasses", and "glass" for the +1 pill.
  final String unit;
  final String unitOne;
  final String icon;

  /// Minutes after midnight of the daily reminder, or null.
  final int? remindAtMinutes;
  final bool trackStreak;
  final String? linkedAlarmId;

  /// Day of a one-time goal.
  final DateTime? date;
  final DateTime createdAt;

  Color get color => GoalIcons.colorOf(icon);
  bool get counts => kind == GoalKind.count;

  /// Whether the goal is planned on [day] (daily habits, count goals and
  /// one-time goals; weekly targets have no fixed days).
  bool plannedOn(DateTime day) => switch (type) {
    GoalType.dailyHabit => weekdays.contains(day.weekday),
    GoalType.weeklyTarget => false,
    GoalType.oneTime => date != null && _sameDay(date!, day),
  };

  /// Today's reminder time on [day].
  DateTime? remindOn(DateTime day) => remindAtMinutes == null
      ? null
      : DateTime(
          day.year,
          day.month,
          day.day,
          remindAtMinutes! ~/ 60,
          remindAtMinutes! % 60,
        );

  Goal copyWith({
    String? title,
    GoalType? type,
    GoalKind? kind,
    Set<int>? weekdays,
    int? target,
    String? unit,
    String? unitOne,
    String? icon,
    int? Function()? remindAtMinutes,
    bool? trackStreak,
    String? Function()? linkedAlarmId,
    DateTime? Function()? date,
  }) => Goal(
    id: id,
    createdAt: createdAt,
    title: title ?? this.title,
    type: type ?? this.type,
    kind: kind ?? this.kind,
    weekdays: weekdays ?? this.weekdays,
    target: target ?? this.target,
    unit: unit ?? this.unit,
    unitOne: unitOne ?? this.unitOne,
    icon: icon ?? this.icon,
    remindAtMinutes: remindAtMinutes != null
        ? remindAtMinutes()
        : this.remindAtMinutes,
    trackStreak: trackStreak ?? this.trackStreak,
    linkedAlarmId: linkedAlarmId != null ? linkedAlarmId() : this.linkedAlarmId,
    date: date != null ? date() : this.date,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'type': type.name,
    'kind': kind.name,
    'weekdays': (weekdays.toList()..sort()),
    'target': target,
    'unit': unit,
    'unitOne': unitOne,
    'icon': icon,
    'remindAt': remindAtMinutes,
    'trackStreak': trackStreak,
    'linkedAlarmId': linkedAlarmId,
    if (date != null) 'date': date!.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    type: GoalType.values.asNameMap()[j['type']] ?? GoalType.dailyHabit,
    kind: GoalKind.values.asNameMap()[j['kind']] ?? GoalKind.check,
    weekdays: {for (final d in (j['weekdays'] as List? ?? const [])) d as int},
    target: j['target'] as int? ?? 1,
    unit: j['unit'] as String? ?? '',
    unitOne: j['unitOne'] as String? ?? '',
    icon: j['icon'] as String? ?? 'target',
    remindAtMinutes: j['remindAt'] as int?,
    trackStreak: j['trackStreak'] as bool? ?? true,
    linkedAlarmId: j['linkedAlarmId'] as String?,
    date: j['date'] == null ? null : DateTime.parse(j['date'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
  );

  @override
  bool operator ==(Object other) =>
      other is Goal &&
      other.id == id &&
      other.title == title &&
      other.type == type &&
      other.kind == kind &&
      setEquals(other.weekdays, weekdays) &&
      other.target == target &&
      other.unit == unit &&
      other.unitOne == unitOne &&
      other.icon == icon &&
      other.remindAtMinutes == remindAtMinutes &&
      other.trackStreak == trackStreak &&
      other.linkedAlarmId == linkedAlarmId &&
      other.date == date &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    type,
    kind,
    Object.hashAllUnordered(weekdays),
    target,
    unit,
    unitOne,
    icon,
    remindAtMinutes,
    trackStreak,
    linkedAlarmId,
    date,
    createdAt,
  );
}

/// Progress on one day: a tick (1) or a count (5 glasses).
@immutable
class GoalCheckIn {
  const GoalCheckIn({
    required this.goalId,
    required this.day,
    required this.value,
  });

  final String goalId;

  /// Date only.
  final DateTime day;
  final int value;

  Map<String, dynamic> toJson() => {
    'goalId': goalId,
    'day': day.toIso8601String(),
    'value': value,
  };

  factory GoalCheckIn.fromJson(Map<String, dynamic> j) => GoalCheckIn(
    goalId: j['goalId'] as String,
    day: DateTime.parse(j['day'] as String),
    value: j['value'] as int? ?? 1,
  );

  @override
  bool operator ==(Object other) =>
      other is GoalCheckIn &&
      other.goalId == goalId &&
      other.day == day &&
      other.value == value;

  @override
  int get hashCode => Object.hash(goalId, day, value);
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _date(DateTime d) => DateTime(d.year, d.month, d.day);

/// Monday of [d]'s week.
DateTime weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day - d.weekday + 1);

/// Check-in values of one goal, by day.
class GoalLog {
  GoalLog(Goal goal, Iterable<GoalCheckIn> all)
    : _goal = goal,
      _values = {
        for (final c in all)
          if (c.goalId == goal.id) _date(c.day): c.value,
      };

  final Goal _goal;
  final Map<DateTime, int> _values;

  int valueOn(DateTime day) => _values[_date(day)] ?? 0;

  bool doneOn(DateTime day) =>
      valueOn(day) >= (_goal.counts ? math.max(1, _goal.target) : 1);

  /// Days with a check-in from [from] (inclusive) to [to] (exclusive).
  int doneBetween(DateTime from, DateTime to) {
    var n = 0;
    for (
      var d = _date(from);
      d.isBefore(to);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      if (doneOn(d)) n++;
    }
    return n;
  }
}

/// Ring numbers ("5/7"): a daily habit is days done this week of the
/// days planned this week; a count goal is today's count of its target;
/// a weekly target is done this week of the target; one time is 0/1 or 1/1.
(int, int) goalProgress(Goal g, Iterable<GoalCheckIn> checkIns, DateTime now) {
  final log = GoalLog(g, checkIns);
  final monday = weekStart(now);
  final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
  switch (g.type) {
    case GoalType.dailyHabit when g.counts:
      return (log.valueOn(now), g.target);
    case GoalType.dailyHabit:
      var done = 0;
      for (var i = 0; i < 7; i++) {
        final d = DateTime(monday.year, monday.month, monday.day + i);
        if (g.plannedOn(d) && log.doneOn(d)) done++;
      }
      return (done, g.weekdays.length);
    case GoalType.weeklyTarget:
      return (
        math.min(log.doneBetween(monday, nextMonday), g.target),
        g.target,
      );
    case GoalType.oneTime:
      final done = g.date != null && log.doneOn(g.date!);
      return (done ? 1 : 0, 1);
  }
}

/// Planned days in a row with a check-in, counting back from today (today
/// counts if done, otherwise from yesterday). Days the habit isn't planned
/// are skipped. Only daily habits have streaks.
int goalStreak(Goal g, Iterable<GoalCheckIn> checkIns, DateTime now) {
  if (g.type != GoalType.dailyHabit || g.weekdays.isEmpty) return 0;
  final log = GoalLog(g, checkIns);
  var day = _date(now);
  if (!log.doneOn(day)) day = DateTime(day.year, day.month, day.day - 1);
  var streak = 0;
  // Stop at the goal's start, and after a year as a safety net.
  final start = _date(g.createdAt);
  for (var i = 0; i < 366 && !day.isBefore(start); i++) {
    if (g.plannedOn(day)) {
      if (!log.doneOn(day)) break;
      streak++;
    }
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}

/// The week card: check-ins done and planned this week, and each day's
/// share (0..1) of what was planned that day. Weekly targets count their
/// target in the week total and their check-ins on the day they happened.
({int done, int planned, List<double> days}) weekSummary(
  Iterable<Goal> goals,
  Iterable<GoalCheckIn> checkIns,
  DateTime now,
) {
  final monday = weekStart(now);
  var done = 0, planned = 0;
  final dayDone = List.filled(7, 0), dayPlanned = List.filled(7, 0);
  for (final g in goals) {
    final log = GoalLog(g, checkIns);
    var weekly = 0;
    for (var i = 0; i < 7; i++) {
      final d = DateTime(monday.year, monday.month, monday.day + i);
      if (g.type == GoalType.weeklyTarget) {
        if (log.doneOn(d) && weekly < g.target) {
          weekly++;
          dayDone[i]++;
          dayPlanned[i]++;
        }
      } else if (g.plannedOn(d)) {
        dayPlanned[i]++;
        planned++;
        if (log.doneOn(d)) {
          dayDone[i]++;
          done++;
        }
      }
    }
    if (g.type == GoalType.weeklyTarget) {
      planned += g.target;
      done += weekly;
    }
  }
  return (
    done: done,
    planned: planned,
    days: [
      for (var i = 0; i < 7; i++)
        dayPlanned[i] == 0 ? 0.0 : dayDone[i] / dayPlanned[i],
    ],
  );
}

/// "Drink 8 glasses of water" → (8, "glasses"), for "Count it".
(int, String)? parseCount(String title) {
  final m = RegExp(r'(\d+)\s+(\p{L}+)', unicode: true).firstMatch(title);
  if (m == null) return null;
  final n = int.parse(m.group(1)!);
  if (n < 2 || n > 999) return null;
  return (n, m.group(2)!);
}

/// English singular for the +1 pill ("glasses" → "glass"); other
/// languages keep the word as written.
String singularUnit(String unit, String code) {
  if (code != 'en') return unit;
  final u = unit.toLowerCase();
  if (u.endsWith('sses') || u.endsWith('ches') || u.endsWith('shes')) {
    return unit.substring(0, unit.length - 2);
  }
  if (u.endsWith('s') && !u.endsWith('ss')) {
    return unit.substring(0, unit.length - 1);
  }
  return unit;
}
