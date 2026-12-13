import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/settings_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/utils/safe_json.dart';
import 'package:its_time/services/telemetry/analytics.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Puts a task's "Remind me" on the OS schedule. Tests swap in a fake.
abstract interface class TaskScheduler {
  /// Schedules (or replaces) the reminder, or removes it when the task
  /// is done, unscheduled, has no reminder or its time has passed.
  Future<void> scheduleTask(PlannerTask task, NotificationTexts texts);

  Future<void> cancelTask(PlannerTask task);
}

class NoopTaskScheduler implements TaskScheduler {
  const NoopTaskScheduler();

  @override
  Future<void> scheduleTask(PlannerTask task, NotificationTexts texts) async {}

  @override
  Future<void> cancelTask(PlannerTask task) async {}
}

final taskSchedulerProvider = Provider<TaskScheduler>(
  (ref) => const NoopTaskScheduler(),
);

/// Planner tasks, kept on the phone as JSON in shared preferences.
final tasksProvider = NotifierProvider<TaskRepository, List<PlannerTask>>(
  TaskRepository.new,
);

class TaskRepository extends Notifier<List<PlannerTask>> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  TaskScheduler get _scheduler => ref.read(taskSchedulerProvider);

  /// Schedules the task's "Remind me", or removes it while Settings has
  /// reminder notifications off.
  /// Never throws: see `ReminderRepository._sync`.
  Future<void> _sync(PlannerTask task, [NotificationTexts? texts]) async {
    try {
      await (ref.read(notificationSettingsProvider).allowsReminders
          ? _scheduler.scheduleTask(
              task,
              texts ?? ref.read(notificationTextsProvider),
            )
          : _scheduler.cancelTask(task));
    } on Object catch (e, st) {
      AppLog.error('Task reminder not scheduled', e, st);
    }
  }

  @override
  List<PlannerTask> build() {
    ref.listen(notificationTextsProvider, (_, texts) {
      for (final t in state) {
        unawaited(_sync(t, texts));
      }
    });
    ref.listen(notificationSettingsProvider, (_, _) {
      for (final t in state) {
        unawaited(_sync(t));
      }
    });
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(AppPrefKeys.plannerTasks);
    if (raw == null) return const [];
    return decodeList(raw, PlannerTask.fromJson);
  }

  PlannerTask? byId(String id) {
    for (final t in state) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// A new task on [day] at the next full hour (or the day's 9 AM when
  /// [day] isn't today); not stored until [save].
  PlannerTask draft({DateTime? day}) {
    final now = AppUtils.now();
    final d = day ?? now;
    final isToday =
        d.year == now.year && d.month == now.month && d.day == now.day;
    return PlannerTask(
      id: now.microsecondsSinceEpoch.toString(),
      notificationId: NotificationIds.nextTaskId(
        state.map((t) => t.notificationId),
      ),
      title: '',
      start: isToday
          ? DateTime(now.year, now.month, now.day, now.hour + 1)
          : DateTime(d.year, d.month, d.day, 9),
    );
  }

  Future<void> save(PlannerTask task) async {
    final i = state.indexWhere((t) => t.id == task.id);
    if (i < 0 && !_restoring) Analytics.taskCreated(task);
    state = i < 0
        ? [...state, task]
        : [...state.sublist(0, i), task, ...state.sublist(i + 1)];
    await _persist();
    await _sync(task);
  }

  Future<void> delete(String id) async {
    final task = byId(id);
    if (task == null) return;
    Analytics.taskDeleted();
    state = [...state.where((t) => t.id != id)];
    await _persist();
    await _scheduler.cancelTask(task);
  }

  Future<void> restore(PlannerTask task) async {
    _restoring = true;
    try {
      await save(task);
    } finally {
      _restoring = false;
    }
  }

  bool _restoring = false;

  Future<void> toggleDone(String id) async {
    final t = byId(id);
    if (t == null) return;
    final done = !t.done;
    if (done) Analytics.taskCompleted();
    await save(
      t.copyWith(done: done, completedAt: () => done ? AppUtils.now() : null),
    );
  }

  Future<void> _persist() => _prefs.setString(
    AppPrefKeys.plannerTasks,
    jsonEncode([for (final t in state) t.toJson()]),
  );
}
