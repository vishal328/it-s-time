import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/services/settings_service.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/utils/safe_json.dart';
import 'package:its_time/services/telemetry/analytics.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Reminders, kept on the phone as JSON in shared preferences. Every
/// change also updates the OS notification.
final remindersProvider = NotifierProvider<ReminderRepository, List<Reminder>>(
  ReminderRepository.new,
);

/// Reads and writes the stored list. Shared with the notification action
/// handler, which runs in a background isolate without providers.
abstract final class ReminderStore {
  static List<Reminder> load(SharedPreferences prefs) {
    final raw = prefs.getString(AppPrefKeys.reminders);
    if (raw == null) return const [];
    return decodeList(raw, Reminder.fromJson);
  }

  static Future<void> save(SharedPreferences prefs, List<Reminder> list) =>
      prefs.setString(
        AppPrefKeys.reminders,
        jsonEncode([for (final r in list) r.toJson()]),
      );

  /// Mark done from the list or a notification. A one-off becomes done
  /// with [now] as completedAt; a repeating one stays active and moves to
  /// its next time after the one being dismissed.
  static Reminder markDone(Reminder r, DateTime now) {
    if (!r.repeats) return r.copyWith(done: true, completedAt: () => now);
    final current = r.nextOccurrence(now);
    return r.copyWith(
      at: r.nextOccurrence(current.add(const Duration(minutes: 1))),
    );
  }

  /// Name of the port the main isolate listens on, so a Mark done tapped
  /// in a notification shows up in an open list straight away.
  static const changedPort = 'its_time.reminders_changed';
}

class ReminderRepository extends Notifier<List<Reminder>> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  ReminderScheduler get _scheduler => ref.read(reminderSchedulerProvider);
  NotificationTexts get _texts => ref.read(notificationTextsProvider);

  /// Schedules [r]'s notification, or removes it when [r] is done or the
  /// Settings switches turn its kind off (the reminder itself is kept).
  /// Never throws: a notification that can't be scheduled must not stop
  /// the reminder from being saved (or its editor from closing).
  Future<void> _sync(Reminder r, [NotificationTexts? texts]) async {
    try {
      final allowed = ref.read(notificationSettingsProvider).allowsReminders;
      await (r.done || !allowed
          ? _scheduler.cancel(r)
          : _scheduler.schedule(r, texts ?? _texts));
    } on Object catch (e, st) {
      AppLog.error('Reminder notification not scheduled', e, st);
    }
  }

  @override
  List<Reminder> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    _listenForBackgroundChanges(prefs);
    // New language: re-schedule so pending notifications use it.
    ref.listen(notificationTextsProvider, (_, texts) {
      for (final r in state) {
        if (!r.done) unawaited(_sync(r, texts));
      }
    });
    // Settings → Notifications: cancel or re-schedule.
    ref.listen(notificationSettingsProvider, (_, _) {
      for (final r in state) {
        unawaited(_sync(r));
      }
    });
    return ReminderStore.load(prefs);
  }

  /// The notification action handler writes prefs in another isolate.
  /// Reload when it says so, and whenever the app comes back.
  void _listenForBackgroundChanges(SharedPreferences prefs) {
    Future<void> reload() async {
      await prefs.reload();
      if (ref.mounted) state = ReminderStore.load(prefs);
    }

    final port = ReceivePort();
    IsolateNameServer.removePortNameMapping(ReminderStore.changedPort);
    IsolateNameServer.registerPortWithName(
      port.sendPort,
      ReminderStore.changedPort,
    );
    final sub = port.listen((_) => reload());
    final lifecycle = AppLifecycleListener(onResume: reload);
    ref.onDispose(() {
      sub.cancel();
      port.close();
      IsolateNameServer.removePortNameMapping(ReminderStore.changedPort);
      lifecycle.dispose();
    });
  }

  Reminder? byId(String id) {
    for (final r in state) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// A new reminder at the next full hour; not stored until [save].
  Reminder draft() {
    final now = AppUtils.now();
    return Reminder(
      id: now.microsecondsSinceEpoch.toString(),
      notificationId: NotificationIds.nextReminderId(
        state.map((r) => r.notificationId),
      ),
      title: '',
      at: nextFullHour(now),
    );
  }

  /// Adds or replaces [r] and (re)schedules its notification.
  Future<void> save(Reminder r) async {
    if (!_restoring && byId(r.id) == null) Analytics.reminderCreated(r);
    _put(r);
    await _persist();
    await _sync(r);
  }

  Future<void> delete(String id) async {
    final r = byId(id);
    if (r == null) return;
    Analytics.reminderDeleted();
    state = [...state.where((x) => x.id != id)];
    await _persist();
    await _scheduler.cancel(r);
  }

  /// Puts a deleted or changed reminder back (Undo).
  Future<void> restore(Reminder r) async {
    _restoring = true;
    try {
      await save(r);
    } finally {
      _restoring = false;
    }
  }

  /// Undo puts a reminder back: not a new one for analytics.
  bool _restoring = false;

  Future<void> markDone(String id) async {
    final r = byId(id);
    if (r != null) Analytics.reminderCompleted(repeats: r.repeats);
    if (r != null) await save(ReminderStore.markDone(r, AppUtils.now()));
  }

  /// Done tab: tick again to make a one-off active.
  Future<void> markNotDone(String id) async {
    final r = byId(id);
    if (r != null) await save(r.copyWith(done: false, completedAt: () => null));
  }

  /// Replaces the reminders a goal keeps (its "Remind me") with [next].
  Future<void> replaceForGoal(String goalId, List<Reminder> next) async {
    final old = state.where((r) => r.goalId == goalId).toList();
    state = [...state.where((r) => r.goalId != goalId), ...next];
    await _persist();
    for (final r in old) {
      await _scheduler.cancel(r);
    }
    for (final r in next) {
      await _sync(r);
    }
  }

  /// Planner: tick or untick one occurrence. A one-off is marked done or
  /// not; a repeating one moves its next time past [occurrence], or back
  /// to it.
  Future<void> toggleOccurrence(String id, DateTime occurrence) async {
    final r = byId(id);
    if (r == null) return;
    if (!r.repeats) {
      return r.done ? markNotDone(id) : markDone(id);
    }
    final done = r.at.isAfter(occurrence);
    await save(
      r.copyWith(
        at: done
            ? occurrence
            : r.nextOccurrence(occurrence.add(const Duration(minutes: 1))),
      ),
    );
  }

  void _put(Reminder r) {
    final i = state.indexWhere((x) => x.id == r.id);
    state = i < 0
        ? [...state, r]
        : [...state.sublist(0, i), r, ...state.sublist(i + 1)];
  }

  Future<void> _persist() => ReminderStore.save(_prefs, state);
}
