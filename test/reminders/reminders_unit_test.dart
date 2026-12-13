import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_actions.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/profile_service.dart';

import '../test_helpers.dart';
import 'sample_reminders.dart';

Reminder _r(
  String id,
  DateTime at, {
  ReminderRepeat repeat = ReminderRepeat.once,
}) => Reminder(
  id: id,
  notificationId: id.hashCode & 0xffff,
  title: id,
  at: at,
  repeat: repeat,
);

Map<ReminderGroup, List<String>> _groups(List<Reminder> list, DateTime now) => {
  for (final (g, items) in groupUpcoming(list, now))
    g: [for (final r in items) r.id],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('groupUpcoming', () {
    test('design sample at noon', () {
      expect(_groups(sampleReminders, designNow), {
        ReminderGroup.overdue: ['expense'],
        ReminderGroup.today: ['call', 'medicine'],
        ReminderGroup.tomorrow: ['bill'],
      });
    });

    test('across midnight: 23:50 vs 00:10', () {
      final list = [
        _r('justAfterMidnight', DateTime(2026, 12, 6, 0, 10)),
        _r('lateTonight', DateTime(2026, 12, 5, 23, 55)),
        _r('dayAfter', DateTime(2026, 12, 7, 0, 0)),
      ];
      expect(_groups(list, DateTime(2026, 12, 5, 23, 50)), {
        ReminderGroup.today: ['lateTonight'],
        ReminderGroup.tomorrow: ['justAfterMidnight'],
        ReminderGroup.later: ['dayAfter'],
      });
      // Twenty minutes later the day has turned.
      expect(_groups(list, DateTime(2026, 12, 6, 0, 5)), {
        ReminderGroup.overdue: ['lateTonight'],
        ReminderGroup.today: ['justAfterMidnight'],
        ReminderGroup.tomorrow: ['dayAfter'],
      });
    });

    test('repeating reminders are never overdue', () {
      final list = [
        _r(
          'dailyPassed',
          DateTime(2026, 11, 1, 9),
          repeat: ReminderRepeat.daily,
        ),
        _r(
          'dailyLater',
          DateTime(2026, 11, 1, 21),
          repeat: ReminderRepeat.daily,
        ),
        // 1 Nov 2026 is a Sunday; the next Sunday after Sat 5 Dec is the 6th.
        _r('weekly', DateTime(2026, 11, 1, 8), repeat: ReminderRepeat.weekly),
        _r(
          'weeklyMonday',
          DateTime(2026, 11, 2, 8),
          repeat: ReminderRepeat.weekly,
        ),
      ];
      expect(_groups(list, designNow), {
        ReminderGroup.today: ['dailyLater'],
        ReminderGroup.tomorrow: ['weekly', 'dailyPassed'],
        ReminderGroup.later: ['weeklyMonday'],
      });
      expect(list[0].nextOccurrence(designNow), DateTime(2026, 12, 6, 9));
      expect(list[3].nextOccurrence(designNow), DateTime(2026, 12, 7, 8));
    });

    test('done reminders are left out; Done list is newest first', () {
      expect(upcomingCount(sampleReminders), 4);
      final done = [
        _r(
          'a',
          DateTime(2026, 12, 1),
        ).copyWith(done: true, completedAt: () => DateTime(2026, 12, 1)),
        _r(
          'b',
          DateTime(2026, 12, 2),
        ).copyWith(done: true, completedAt: () => DateTime(2026, 12, 3)),
      ];
      expect(groupUpcoming(done, designNow), isEmpty);
      expect(doneReminders(done).map((r) => r.id), ['b', 'a']);
    });

    test('a new reminder defaults to the next full hour', () {
      expect(
        nextFullHour(DateTime(2026, 12, 5, 19, 30)),
        DateTime(2026, 12, 5, 20),
      );
      expect(
        nextFullHour(DateTime(2026, 12, 5, 23, 10)),
        DateTime(2026, 12, 6),
      );
    });
  });

  group('mark done', () {
    test('one-off becomes done with completedAt', () {
      final r = ReminderStore.markDone(sampleReminders[2], designNow);
      expect(r.done, isTrue);
      expect(r.completedAt, designNow);
    });

    test('repeating stays active and moves to its next time', () {
      final r = ReminderStore.markDone(sampleReminders[1], designNow);
      expect(r.done, isFalse);
      expect(r.completedAt, isNull);
      // Tonight's 9 PM is dismissed: next is tomorrow 9 PM.
      expect(r.nextOccurrence(designNow), DateTime(2026, 12, 6, 21));
    });
  });

  group('notification ids', () {
    test('snooze ids never clash with reminders or other features', () {
      for (final id in [
        NotificationIds.reminderMin,
        500,
        NotificationIds.reminderMax,
      ]) {
        final s = NotificationIds.snoozeOf(id);
        expect(s, greaterThan(NotificationIds.reminderMax));
        expect(s, lessThan(NotificationIds.alarmBase));
      }
    });

    test('next id skips taken ones and wraps', () {
      expect(NotificationIds.nextReminderId([]), 1);
      expect(NotificationIds.nextReminderId([1, 2, 5]), 6);
      expect(
        NotificationIds.nextReminderId([NotificationIds.reminderMax, 1]),
        2,
      );
    });
  });

  test('JSON round trip keeps every field', () {
    for (final r in sampleReminders) {
      expect(Reminder.fromJson(r.toJson()), r);
    }
  });

  group('notification actions', () {
    late FakeReminderScheduler scheduler;
    setUp(() => scheduler = FakeReminderScheduler());

    Future<Reminder?> act(String action, String id) async {
      final prefs = await fakePrefs({
        'locale': 'en',
        'reminders': remindersJson(sampleReminders),
      });
      final result = await ReminderActions.handle(
        prefs: prefs,
        actionId: action,
        reminderId: id,
        scheduler: scheduler,
        now: designNow,
      );
      // What was stored is what came back.
      expect(ReminderStore.load(prefs).firstWhere((r) => r.id == id), result);
      return result;
    }

    test('Mark done on a one-off: done and cancelled', () async {
      final r = await act(ReminderActions.done, 'call');
      expect(r!.done, isTrue);
      expect(scheduler.cancelled, [3]);
      expect(scheduler.scheduled, isEmpty);
    });

    test('Mark done on a repeating one: re-scheduled for next time', () async {
      final r = await act(ReminderActions.done, 'medicine');
      expect(r!.done, isFalse);
      expect(
        scheduler.scheduled[2]!.nextOccurrence(designNow),
        DateTime(2026, 12, 6, 21),
      );
    });

    test('Snooze: a one-off copy in 10 min on the snooze id', () async {
      await act(ReminderActions.snooze, 'medicine');
      expect(scheduler.snoozed, {
        NotificationIds.snoozeOf(2): DateTime(2026, 12, 5, 12, 10),
      });
    });

    test('unknown reminder is ignored', () async {
      final prefs = await fakePrefs({
        'reminders': remindersJson(sampleReminders),
      });
      expect(
        await ReminderActions.handle(
          prefs: prefs,
          actionId: ReminderActions.done,
          reminderId: 'gone',
          scheduler: scheduler,
          now: designNow,
        ),
        isNull,
      );
    });
  });

  group('repository', () {
    late FakeReminderScheduler scheduler;
    late ProviderContainer c;
    setUp(() async {
      useClock(designNow);
      scheduler = FakeReminderScheduler();
      final prefs = await fakePrefs({
        'locale': 'en',
        'reminders': remindersJson(sampleReminders),
      });
      c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          reminderSchedulerProvider.overrideWithValue(scheduler),
        ],
      );
      addTearDown(c.dispose);
    });

    test('save schedules, delete cancels, restore schedules again', () async {
      final repo = c.read(remindersProvider.notifier);
      final draft = repo.draft();
      expect(draft.notificationId, 6);
      expect(draft.at, DateTime(2026, 12, 5, 13));
      await repo.save(draft.copyWith(title: 'Stretch'));
      expect(scheduler.scheduled.keys, [6]);
      await repo.delete(draft.id);
      expect(scheduler.cancelled, [6]);
      expect(c.read(remindersProvider).length, 5);
    });

    test('language change re-schedules active reminders', () async {
      // As in main(): the app keeps a listener on the repository.
      c.listen(remindersProvider, (_, _) {});
      await c.read(profileProvider.notifier).setLocale('de');
      await c.pump();
      expect(scheduler.scheduled.keys.toSet(), {1, 2, 3, 4});
    });
  });
}
