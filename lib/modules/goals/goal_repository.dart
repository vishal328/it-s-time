import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/goals/goal.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/utils/safe_json.dart';
import 'package:its_time/services/telemetry/analytics.dart';

@immutable
class GoalsState {
  const GoalsState({this.goals = const [], this.checkIns = const []});

  final List<Goal> goals;
  final List<GoalCheckIn> checkIns;

  /// Goals still running: one-time goals drop out once done.
  List<Goal> get active => [
    for (final g in goals)
      if (g.type != GoalType.oneTime ||
          g.date == null ||
          !GoalLog(g, checkIns).doneOn(g.date!))
        g,
  ];
}

final goalsProvider = NotifierProvider<GoalRepository, GoalsState>(
  GoalRepository.new,
);

/// Name of a linked alarm ("Wake up"). Null until the Alarms feature
/// exists; it overrides this.
final goalAlarmLabelProvider = Provider.family<String?, String>(
  (ref, alarmId) => null,
);

class GoalRepository extends Notifier<GoalsState> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  /// Stopping a linked alarm up to this long after its time still counts.
  static const linkedAlarmGrace = Duration(minutes: 2);

  @override
  GoalsState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    List<T> load<T>(String key, T Function(Map<String, dynamic>) from) {
      final raw = prefs.getString(key);
      return decodeList(raw, from);
    }

    return GoalsState(
      goals: load(AppPrefKeys.goals, Goal.fromJson),
      checkIns: load(AppPrefKeys.goalCheckIns, GoalCheckIn.fromJson),
    );
  }

  Goal? byId(String id) {
    for (final g in state.goals) {
      if (g.id == id) return g;
    }
    return null;
  }

  Goal draft() {
    final now = AppUtils.now();
    return Goal(
      id: 'g${now.microsecondsSinceEpoch}',
      title: '',
      createdAt: now,
    );
  }

  /// Adds or replaces [goal] and keeps its daily reminder in step.
  Future<void> save(Goal goal) async {
    final goals = state.goals;
    final i = goals.indexWhere((g) => g.id == goal.id);
    if (i < 0) Analytics.goalCreated(goal);
    state = GoalsState(
      goals: i < 0
          ? [...goals, goal]
          : [...goals.sublist(0, i), goal, ...goals.sublist(i + 1)],
      checkIns: state.checkIns,
    );
    await _persist();
    await _syncReminders(goal);
  }

  /// Removes the goal, its check-ins and its reminders.
  Future<void> delete(String id) async {
    if (byId(id) != null) Analytics.goalDeleted();
    state = GoalsState(
      goals: [...state.goals.where((g) => g.id != id)],
      checkIns: [...state.checkIns.where((c) => c.goalId != id)],
    );
    await _persist();
    await ref.read(remindersProvider.notifier).replaceForGoal(id, const []);
  }

  /// Undo for delete: the goal and the check-ins it had.
  Future<void> restore(Goal goal, List<GoalCheckIn> checkIns) async {
    state = GoalsState(
      goals: [...state.goals, goal],
      checkIns: [...state.checkIns, ...checkIns],
    );
    await _persist();
    await _syncReminders(goal);
  }

  int valueOn(String goalId, DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    for (final c in state.checkIns) {
      if (c.goalId == goalId && c.day == d) return c.value;
    }
    return 0;
  }

  Future<void> setValue(String goalId, DateTime day, int value) async {
    final d = DateTime(day.year, day.month, day.day);
    final goal = byId(goalId);
    if (goal != null && value > valueOn(goalId, d)) {
      Analytics.goalCheckIn(goal);
    }
    state = GoalsState(
      goals: state.goals,
      checkIns: [
        ...state.checkIns.where((c) => !(c.goalId == goalId && c.day == d)),
        if (value > 0) GoalCheckIn(goalId: goalId, day: d, value: value),
      ],
    );
    await _persist();
  }

  /// "+ 1 glass".
  Future<void> addOne(String goalId, DateTime day) =>
      setValue(goalId, day, valueOn(goalId, day) + 1);

  /// Tick or untick [day] (count goals jump to their target or to 0).
  Future<void> toggle(String goalId, DateTime day) async {
    final g = byId(goalId);
    if (g == null) return;
    final done = GoalLog(g, state.checkIns).doneOn(day);
    await setValue(goalId, day, done ? 0 : (g.counts ? g.target : 1));
  }

  /// Called by the alarm feature when an alarm stops (not snoozes). Goals
  /// linked to it get today's check-in when it was stopped on time.
  Future<void> onAlarmStopped({
    required String alarmId,
    required DateTime scheduledAt,
    required DateTime stoppedAt,
  }) async {
    if (stoppedAt.isAfter(scheduledAt.add(linkedAlarmGrace))) return;
    for (final g in state.goals) {
      if (g.kind == GoalKind.linkedAlarm && g.linkedAlarmId == alarmId) {
        await setValue(g.id, stoppedAt, 1);
      }
    }
  }

  /// Daily reminders for "Remind me": one daily reminder when the goal
  /// runs every day (or is a weekly target), else one weekly reminder per
  /// chosen weekday; a one-time goal gets a one-off on its date.
  @visibleForTesting
  static List<Reminder> remindersFor(
    Goal g,
    DateTime now,
    Iterable<int> usedIds,
  ) {
    final minutes = g.remindAtMinutes;
    if (minutes == null) return const [];
    final used = [...usedIds];
    Reminder make(DateTime at, ReminderRepeat repeat, int n) {
      final id = NotificationIds.nextReminderId(used);
      used.add(id);
      return Reminder(
        id: '${g.id}-r$n',
        notificationId: id,
        title: g.title,
        at: at,
        repeat: repeat,
        goalId: g.id,
      );
    }

    DateTime todayAt() =>
        DateTime(now.year, now.month, now.day, minutes ~/ 60, minutes % 60);

    switch (g.type) {
      case GoalType.oneTime:
        final d = g.date;
        if (d == null) return const [];
        final at = DateTime(
          d.year,
          d.month,
          d.day,
          minutes ~/ 60,
          minutes % 60,
        );
        return at.isAfter(now) ? [make(at, ReminderRepeat.once, 0)] : const [];
      case GoalType.weeklyTarget:
        return [make(todayAt(), ReminderRepeat.daily, 0)];
      case GoalType.dailyHabit:
        if (g.weekdays.length == 7) {
          return [make(todayAt(), ReminderRepeat.daily, 0)];
        }
        final base = todayAt();
        return [
          for (final wd in (g.weekdays.toList()..sort()))
            make(
              DateTime(
                base.year,
                base.month,
                base.day + (wd - base.weekday) % 7,
                base.hour,
                base.minute,
              ),
              ReminderRepeat.weekly,
              wd,
            ),
        ];
    }
  }

  Future<void> _syncReminders(Goal goal) async {
    final reminders = ref.read(remindersProvider.notifier);
    final others = ref
        .read(remindersProvider)
        .where((r) => r.goalId != goal.id)
        .map((r) => r.notificationId);
    await reminders.replaceForGoal(
      goal.id,
      remindersFor(goal, AppUtils.now(), others),
    );
  }

  Future<void> _persist() async {
    await _prefs.setString(
      AppPrefKeys.goals,
      jsonEncode([for (final g in state.goals) g.toJson()]),
    );
    await _prefs.setString(
      AppPrefKeys.goalCheckIns,
      jsonEncode([for (final c in state.checkIns) c.toJson()]),
    );
  }
}
