import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/notification_texts.dart';

/// The design's moment: Saturday 5 December, midday.
final designNow = DateTime(2026, 12, 5, 12);

/// Sets the clock to [now] for one test.
void useClock(DateTime now) {
  final previous = AppUtils.now;
  AppUtils.now = () => now;
  addTearDown(() => AppUtils.now = previous);
}

/// The design's four reminders plus one done.
final sampleReminders = [
  Reminder(
    id: 'expense',
    notificationId: 1,
    title: 'Submit expense report',
    at: DateTime(2026, 12, 5, 11),
  ),
  Reminder(
    id: 'medicine',
    notificationId: 2,
    title: 'Take medicine',
    details: 'After dinner, 1 tablet',
    at: DateTime(2026, 12, 1, 21),
    repeat: ReminderRepeat.daily,
  ),
  Reminder(
    id: 'call',
    notificationId: 3,
    title: 'Call mom',
    details: 'Ask about Sunday lunch plans',
    at: DateTime(2026, 12, 5, 18, 30),
  ),
  Reminder(
    id: 'bill',
    notificationId: 4,
    title: 'Pay electricity bill',
    at: DateTime(2026, 12, 6, 10),
  ),
  Reminder(
    id: 'plants',
    notificationId: 5,
    title: 'Water the plants',
    at: DateTime(2026, 12, 4, 8),
    done: true,
    completedAt: DateTime(2026, 12, 4, 8, 5),
  ),
];

String remindersJson(List<Reminder> list) =>
    jsonEncode([for (final r in list) r.toJson()]);

/// Records what would go to the OS.
class FakeReminderScheduler implements ReminderScheduler {
  final scheduled = <int, Reminder>{};
  final cancelled = <int>[];
  final snoozed = <int, DateTime>{};

  @override
  Future<void> schedule(Reminder r, NotificationTexts texts) async {
    scheduled[r.notificationId] = r;
  }

  @override
  Future<void> cancel(Reminder r) async {
    scheduled.remove(r.notificationId);
    cancelled.add(r.notificationId);
  }

  @override
  Future<void> snooze(Reminder r, DateTime at, NotificationTexts texts) async {
    snoozed[NotificationIds.snoozeOf(r.notificationId)] = at;
  }
}
