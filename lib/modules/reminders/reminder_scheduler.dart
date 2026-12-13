import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/services/notification_texts.dart';

/// Puts reminders on the OS notification schedule. Tests swap in a fake.
abstract interface class ReminderScheduler {
  /// Schedules (or replaces) [r]'s notification at its next time.
  Future<void> schedule(Reminder r, NotificationTexts texts);

  /// Removes [r]'s notification and any snoozed copy.
  Future<void> cancel(Reminder r);

  /// A one-off copy of [r] at [at] (Snooze 10 min), on its own id so the
  /// repeating schedule is untouched.
  Future<void> snooze(Reminder r, DateTime at, NotificationTexts texts);
}

/// Does nothing: used until the notification plugin is set up.
class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  Future<void> schedule(Reminder r, NotificationTexts texts) async {}

  @override
  Future<void> cancel(Reminder r) async {}

  @override
  Future<void> snooze(Reminder r, DateTime at, NotificationTexts t) async {}
}

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => const NoopReminderScheduler(),
);
