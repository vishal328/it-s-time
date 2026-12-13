import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:its_time/modules/planner/agenda.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/services/notification_texts.dart';

/// The design's moment: Saturday 5 December, 9:16 PM.
final plannerNow = DateTime(2026, 12, 5, 21, 16);
final plannerDay = DateTime(2026, 12, 5);

const _steps = [
  TaskStep(id: 's1', text: 'Outline the story', done: true),
  TaskStep(id: 's2', text: 'Make 8 slides', done: true),
  TaskStep(id: 's3', text: 'Rehearse once', done: true),
];

final sampleTasks = <PlannerTask>[
  PlannerTask(
    id: 'slides',
    notificationId: 400001,
    title: 'Finish launch slides',
    start: DateTime(2026, 12, 5, 16),
    duration: const Duration(hours: 1, minutes: 30),
    priority: TaskPriority.high,
    steps: _steps,
    done: true,
    completedAt: DateTime(2026, 12, 5, 17, 20),
  ),
  PlannerTask(
    id: 'plan',
    notificationId: 400002,
    title: 'Plan tomorrow',
    start: DateTime(2026, 12, 5, 21, 30),
    duration: const Duration(minutes: 45),
  ),
  const PlannerTask(
    id: 'groceries',
    notificationId: 400003,
    title: 'Buy groceries',
  ),
  const PlannerTask(
    id: 'train',
    notificationId: 400004,
    title: 'Book train tickets',
  ),
  // Earlier in the week, for the dots: 3, 3, 2, 3, 3.
  for (final (day, n) in [(30, 3), (1, 3), (2, 2), (3, 3), (4, 3)])
    for (var i = 0; i < n; i++)
      PlannerTask(
        id: 'w$day-$i',
        notificationId: 400100 + day * 10 + i,
        title: 'Task $i',
        start: DateTime(2026, day == 30 ? 11 : 12, day, 9 + i * 2),
        done: true,
      ),
];

final sampleReminders = [
  Reminder(
    id: 'call',
    notificationId: 3,
    title: 'Call mom',
    at: DateTime(2026, 12, 5, 18, 30),
    done: true,
    completedAt: DateTime(2026, 12, 5, 18, 35),
  ),
  // Daily, already marked done tonight: next is tomorrow.
  Reminder(
    id: 'medicine',
    notificationId: 2,
    title: 'Take medicine',
    at: DateTime(2026, 12, 6, 21),
    repeat: ReminderRepeat.daily,
  ),
];

/// Alarm and goal blocks, until those features feed the agenda.
final sampleExtras = [
  AgendaItem(
    kind: AgendaKind.alarm,
    id: 'meeting',
    start: DateTime(2026, 12, 5, 14, 15),
    end: DateTime(2026, 12, 5, 15),
    title: 'Team meeting',
    color: AgendaColors.alarm,
    done: true,
    tag: AgendaTag.alarm,
  ),
  AgendaItem(
    kind: AgendaKind.goal,
    id: 'read',
    start: DateTime(2026, 12, 5, 19, 30),
    end: DateTime(2026, 12, 5, 20, 30),
    title: 'Read 20 pages',
    color: AgendaColors.goal,
    tag: AgendaTag.goal,
  ),
];

Override sampleExtrasOverride() => agendaExtrasProvider.overrideWith(
  (ref, day) => sameDay(day, plannerDay) ? sampleExtras : const [],
);

String tasksJson(List<PlannerTask> list) =>
    jsonEncode([for (final t in list) t.toJson()]);

class FakeTaskScheduler implements TaskScheduler {
  final scheduled = <int, PlannerTask>{};
  final cancelled = <int>[];

  @override
  Future<void> scheduleTask(PlannerTask task, NotificationTexts texts) async {
    if (task.done || task.remindAt == null) {
      scheduled.remove(task.notificationId);
    } else {
      scheduled[task.notificationId] = task;
    }
  }

  @override
  Future<void> cancelTask(PlannerTask task) async {
    scheduled.remove(task.notificationId);
    cancelled.add(task.notificationId);
  }
}
