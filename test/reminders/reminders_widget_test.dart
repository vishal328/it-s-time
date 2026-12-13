import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_edit_screen.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';

import '../test_helpers.dart';
import 'sample_reminders.dart';

void main() {
  late FakeReminderScheduler scheduler;

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget screen, {
    List<Reminder>? reminders,
  }) async {
    useClock(designNow);
    scheduler = FakeReminderScheduler();
    await setPhoneSize(tester);
    final c = await pumpScreen(
      tester,
      screen,
      prefs: {
        'locale': 'en',
        'reminders': remindersJson(reminders ?? sampleReminders),
      },
      overrides: [reminderSchedulerProvider.overrideWithValue(scheduler)],
    );
    await settleAssets(tester);
    return c;
  }

  bool enabled(WidgetTester tester, String label) =>
      tester
          .widget<InkWell>(
            find
                .ancestor(of: find.text(label), matching: find.byType(InkWell))
                .first,
          )
          .onTap !=
      null;

  group('edit', () {
    testWidgets('empty title disables both Save buttons', (tester) async {
      await pump(tester, const ReminderEditScreen());
      expect(find.text('New reminder'), findsOneWidget);
      expect(enabled(tester, 'Save'), isFalse);
      expect(enabled(tester, 'Save reminder'), isFalse);

      await tester.enterText(find.byType(TextField).first, 'Stretch');
      await tester.pump();
      expect(enabled(tester, 'Save'), isTrue);
      expect(enabled(tester, 'Save reminder'), isTrue);

      await tester.enterText(find.byType(TextField).first, '   ');
      await tester.pump();
      expect(enabled(tester, 'Save'), isFalse);
    });

    testWidgets('defaults to the next full hour, today', (tester) async {
      await pump(tester, const ReminderEditScreen());
      expect(find.text('1:00 PM'), findsOneWidget);
      expect(find.text('Sat, 5 Dec'), findsOneWidget);
    });

    testWidgets('When chips set the date', (tester) async {
      await pump(tester, const ReminderEditScreen());
      await tester.tap(find.text('Tomorrow'));
      await tester.pumpAndSettle();
      expect(find.text('Sun, 6 Dec'), findsOneWidget);
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('Sat, 5 Dec'), findsOneWidget);
    });

    testWidgets('a past one-off shows the error and cannot be saved', (
      tester,
    ) async {
      await pump(tester, const ReminderEditScreen(reminderId: 'expense'));
      expect(find.text('Edit reminder'), findsOneWidget);
      expect(
        find.text('This time has passed. Pick a later time.'),
        findsOneWidget,
      );
      expect(enabled(tester, 'Save reminder'), isFalse);
      // Moving it to tomorrow fixes it.
      await tester.tap(find.text('Tomorrow'));
      await tester.pumpAndSettle();
      expect(find.textContaining('This time has passed'), findsNothing);
      expect(enabled(tester, 'Save reminder'), isTrue);
    });

    testWidgets('Save stores and schedules the reminder', (tester) async {
      final c = await pump(tester, const ReminderEditScreen());
      await tester.enterText(find.byType(TextField).first, 'Stretch');
      await tester.enterText(find.byType(TextField).at(1), 'Five minutes');
      await tester.tap(find.text('Daily'));
      await tester.pump();
      await tester.tap(find.text('Save reminder'));
      await tester.pumpAndSettle();
      final saved = c.read(remindersProvider).last;
      expect(saved.title, 'Stretch');
      expect(saved.details, 'Five minutes');
      expect(saved.repeat, ReminderRepeat.daily);
      expect(saved.at, DateTime(2026, 12, 5, 13));
      expect(scheduler.scheduled[saved.notificationId], saved);
    });
  });

  group('list', () {
    testWidgets('shows groups and the upcoming count', (tester) async {
      await pump(tester, const ReminderListScreen());
      expect(find.text('4 upcoming'), findsOneWidget);
      for (final label in ['Overdue', 'Tomorrow']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Today, 11:00 AM'), findsOneWidget);
      expect(find.text('9:00 PM'), findsOneWidget);
      expect(find.text('Daily'), findsOneWidget);
      expect(find.text('Sun 6 Dec, 10:00 AM'), findsOneWidget);
      expect(find.text('Water the plants'), findsNothing);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Water the plants'), findsOneWidget);
    });

    testWidgets('Mark done, then Undo', (tester) async {
      final c = await pump(tester, const ReminderListScreen());
      await tester.tap(find.byType(CheckCircle).first);
      await tester.pumpAndSettle();
      expect(find.text('Marked done'), findsOneWidget);
      expect(find.text('3 upcoming'), findsOneWidget);
      expect(c.read(remindersProvider.notifier).byId('expense')!.done, isTrue);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('4 upcoming'), findsOneWidget);
      expect(c.read(remindersProvider.notifier).byId('expense')!.done, isFalse);
    });

    testWidgets('swipe to delete, then Undo', (tester) async {
      final c = await pump(tester, const ReminderListScreen());
      await tester.drag(find.text('Call mom'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Call mom'), findsNothing);
      expect(find.text('Reminder deleted'), findsOneWidget);
      expect(scheduler.cancelled, [3]);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Call mom'), findsOneWidget);
      expect(c.read(remindersProvider).length, 5);
    });

    testWidgets('empty state', (tester) async {
      await pump(tester, const ReminderListScreen(), reminders: const []);
      expect(find.text('No reminders yet'), findsOneWidget);
      expect(
        find.text("Add one and we'll remind you on time."),
        findsOneWidget,
      );
      await tester.tap(find.text('Add reminder'));
      await tester.pumpAndSettle();
      expect(find.text('New reminder'), findsOneWidget);
    });

    testWidgets('Delete in the editor offers Undo on the list', (tester) async {
      await pump(tester, const ReminderListScreen());
      await tester.tap(find.text('Call mom'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete reminder'));
      await tester.pumpAndSettle();
      expect(find.text('Reminder deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Call mom'), findsOneWidget);
    });
  });
}
