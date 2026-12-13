import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Notification action ids and the iOS category.
abstract final class ReminderActions {
  static const done = 'done';
  static const snooze = 'snooze';
  static const category = 'reminder';
  static const snoozeMinutes = 10;

  /// Mark done or Snooze, tapped on a reminder notification. Runs with
  /// plain prefs so it works in the background isolate. Returns the
  /// reminder as it is now, or null when it no longer exists.
  static Future<Reminder?> handle({
    required SharedPreferences prefs,
    required String? actionId,
    required String? reminderId,
    required ReminderScheduler scheduler,
    required DateTime now,
  }) async {
    if (reminderId == null) return null;
    final list = [...ReminderStore.load(prefs)];
    final i = list.indexWhere((r) => r.id == reminderId);
    if (i < 0) return null;
    final r = list[i];
    final texts = NotificationTexts.fromPrefs(prefs);
    switch (actionId) {
      case done:
        final updated = ReminderStore.markDone(r, now);
        list[i] = updated;
        await ReminderStore.save(prefs, list);
        // Clears a snoozed copy too; a repeating one is put back from its
        // next time.
        await scheduler.cancel(r);
        final allowed = NotificationSettings.fromPrefs(prefs).allowsReminders;
        if (!updated.done && allowed) {
          await scheduler.schedule(updated, texts);
        }
        return updated;
      case snooze:
        await scheduler.snooze(
          r,
          now.add(const Duration(minutes: snoozeMinutes)),
          texts,
        );
        return r;
      default:
        return r;
    }
  }
}
