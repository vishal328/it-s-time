import 'dart:convert';

import 'package:its_time/modules/goals/goal.dart';

/// Saturday 5 December, midday. The week runs Mon 30 Nov to Sun 6 Dec.
final goalsNow = DateTime(2026, 12, 5, 12);
final _created = DateTime(2026, 11, 1);

DateTime _d(int day) => DateTime(2026, day == 30 ? 11 : 12, day);

final sampleGoals = [
  Goal(
    id: 'wake',
    title: 'Wake up by 6:30 AM',
    kind: GoalKind.linkedAlarm,
    icon: 'alarm',
    linkedAlarmId: 'alarm-wake',
    createdAt: _created,
  ),
  Goal(
    id: 'water',
    title: 'Drink 8 glasses of water',
    kind: GoalKind.count,
    weekdays: const {1, 2, 3, 4, 5, 6},
    target: 8,
    unit: 'glasses',
    unitOne: 'glass',
    icon: 'drop',
    trackStreak: false,
    createdAt: _created,
  ),
  Goal(
    id: 'read',
    title: 'Read 20 pages',
    icon: 'book',
    remindAtMinutes: 19 * 60 + 30,
    createdAt: _created,
  ),
  Goal(
    id: 'walk',
    title: 'Walk 30 minutes',
    type: GoalType.weeklyTarget,
    target: 5,
    icon: 'walk',
    createdAt: _created,
  ),
];

final sampleCheckIns = [
  // Wake: Tue to Sat (5-day streak, Monday missed).
  for (final d in [1, 2, 3, 4, 5])
    GoalCheckIn(goalId: 'wake', day: _d(d), value: 1),
  // Water: target met Mon to Fri, 5 glasses so far today.
  for (final d in [30, 1, 2, 3, 4])
    GoalCheckIn(goalId: 'water', day: _d(d), value: 8),
  GoalCheckIn(goalId: 'water', day: _d(5), value: 5),
  // Read: Mon, Tue, Thu, Fri (2-day streak; tonight not yet).
  for (final d in [30, 1, 3, 4])
    GoalCheckIn(goalId: 'read', day: _d(d), value: 1),
  // Walk: Mon, Wed, Fri.
  for (final d in [30, 2, 4]) GoalCheckIn(goalId: 'walk', day: _d(d), value: 1),
];

Map<String, Object> goalPrefs([
  List<Goal>? goals,
  List<GoalCheckIn>? checkIns,
]) => {
  'locale': 'en',
  'goals': jsonEncode([for (final g in goals ?? sampleGoals) g.toJson()]),
  'goal_checkins': jsonEncode([
    for (final c in checkIns ?? sampleCheckIns) c.toJson(),
  ]),
};
