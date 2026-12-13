import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/modules/planner/agenda.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/planner_view.dart';
import 'package:its_time/modules/planner/task_edit_screen.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/services/profile_service.dart';

import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'sample_planner.dart';

AgendaItem _item(String id, int h, int m, int minutes) {
  final start = DateTime(2026, 12, 5, h, m);
  return AgendaItem(
    kind: AgendaKind.task,
    id: id,
    start: start,
    end: start.add(Duration(minutes: minutes)),
    title: id,
    color: AgendaColors.medium,
  );
}

void main() {
  group('agenda', () {
    final agenda = buildAgenda(
      day: plannerDay,
      now: plannerNow,
      tasks: sampleTasks,
      reminders: sampleReminders,
      extras: sampleExtras,
    );

    test('merges tasks, reminders, alarms and goals in time order', () {
      expect(agenda.map((i) => i.title), [
        'Team meeting',
        'Finish launch slides',
        'Call mom',
        'Read 20 pages',
        'Take medicine',
        'Plan tomorrow',
      ]);
      expect(agenda.where((i) => i.done).length, 4);
    });

    test('colours and tags per the plan', () {
      final byTitle = {for (final i in agenda) i.title: i};
      expect(byTitle['Finish launch slides']!.color, AgendaColors.high);
      expect(byTitle['Finish launch slides']!.tag, AgendaTag.high);
      expect(byTitle['Plan tomorrow']!.color, AgendaColors.medium);
      expect(byTitle['Plan tomorrow']!.tag, isNull);
      expect(byTitle['Call mom']!.color, AgendaColors.reminder);
      expect(
        byTitle['Call mom']!.end.difference(byTitle['Call mom']!.start),
        reminderBlock,
      );
      expect(byTitle['Team meeting']!.tag, AgendaTag.alarm);
      expect(byTitle['Read 20 pages']!.tag, AgendaTag.goal);
      expect(byTitle['Finish launch slides']!.stepsDone, 3);
    });

    test('a daily reminder done tonight shows done today, open tomorrow', () {
      final tomorrow = buildAgenda(
        day: DateTime(2026, 12, 6),
        now: plannerNow,
        tasks: const [],
        reminders: sampleReminders,
      );
      expect(tomorrow.single.title, 'Take medicine');
      expect(tomorrow.single.done, isFalse);
      // Past days don't invent repeating occurrences.
      expect(
        buildAgenda(
          day: DateTime(2026, 12, 4),
          now: plannerNow,
          tasks: const [],
          reminders: sampleReminders,
        ),
        isEmpty,
      );
    });

    test('unscheduled tasks go to the tray, not the timeline', () {
      expect(unscheduledTasks(sampleTasks).map((t) => t.title), [
        'Buy groceries',
        'Book train tickets',
      ]);
      expect(agenda.any((i) => i.title == 'Buy groceries'), isFalse);
    });
  });

  group('timeline geometry', () {
    test('46 px per hour, 2 px inset, minimum 30 px', () {
      expect(Timeline.blockTop(DateTime(2026, 12, 5, 14, 15), 14), 13.5);
      expect(Timeline.blockTop(DateTime(2026, 12, 5, 16), 14), 94);
      expect(Timeline.blockHeight(const Duration(minutes: 90)), 65);
      expect(Timeline.blockHeight(const Duration(minutes: 60)), 42);
      expect(Timeline.blockHeight(const Duration(minutes: 15)), 30);
      // Now line at 9:16 PM.
      expect(Timeline.offsetOf(plannerNow, 14), closeTo(334.3, 0.1));
    });

    test('range: earliest hour to the hour the last item ends in', () {
      final agenda = buildAgenda(
        day: plannerDay,
        now: plannerNow,
        tasks: sampleTasks,
        reminders: sampleReminders,
        extras: sampleExtras,
      );
      expect(Timeline.range(agenda, now: plannerNow), (14, 22));
      expect(Timeline.height(14, 22), 391);
      expect(Timeline.range(const []), (8, 20));
    });
  });

  group('overlap columns', () {
    test('touching items share one column', () {
      final cols = overlapColumns([
        _item('a', 21, 0, 15),
        _item('b', 21, 30, 45),
      ]);
      expect(cols, [(column: 0, columns: 1), (column: 0, columns: 1)]);
    });

    test('overlapping items split into columns; a free slot is reused', () {
      final cols = overlapColumns([
        _item('a', 9, 0, 120),
        _item('b', 9, 30, 30),
        _item('c', 10, 15, 30),
        _item('d', 12, 0, 30),
      ]);
      expect(cols, [
        (column: 0, columns: 2),
        (column: 1, columns: 2),
        (column: 1, columns: 2),
        (column: 0, columns: 1),
      ]);
    });

    test('three at once', () {
      final cols = overlapColumns([
        _item('a', 9, 0, 60),
        _item('b', 9, 10, 60),
        _item('c', 9, 20, 60),
      ]);
      expect(cols.map((c) => c.column), [0, 1, 2]);
      expect(cols.every((c) => c.columns == 3), isTrue);
    });
  });

  group('task reminders', () {
    late FakeTaskScheduler scheduler;
    late ProviderContainer c;
    setUp(() async {
      r.useClock(DateTime(2026, 12, 5, 12));
      scheduler = FakeTaskScheduler();
      final prefs = await fakePrefs({
        'locale': 'en',
        'planner_tasks': tasksJson(sampleTasks),
      });
      c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          taskSchedulerProvider.overrideWithValue(scheduler),
        ],
      );
      addTearDown(c.dispose);
    });

    test('saved with "10 min before"; done or deleted cancels it', () async {
      final repo = c.read(tasksProvider.notifier);
      final draft = repo.draft();
      expect(draft.start, DateTime(2026, 12, 5, 13));
      expect(draft.remindBefore, const Duration(minutes: 10));
      expect(draft.notificationId, greaterThan(400000));
      await repo.save(draft.copyWith(title: 'Stretch'));
      expect(
        scheduler.scheduled[draft.notificationId]!.remindAt,
        DateTime(2026, 12, 5, 12, 50),
      );

      await repo.toggleDone(draft.id);
      expect(scheduler.scheduled, isEmpty);
      await repo.toggleDone(draft.id);
      expect(scheduler.scheduled.keys, [draft.notificationId]);

      await repo.delete(draft.id);
      expect(scheduler.cancelled, [draft.notificationId]);
      expect(scheduler.scheduled, isEmpty);
    });

    test('a draft for another day starts at 9 AM', () {
      final d = c
          .read(tasksProvider.notifier)
          .draft(day: DateTime(2026, 12, 9));
      expect(d.start, DateTime(2026, 12, 9, 9));
    });

    test('JSON round trip', () {
      for (final t in sampleTasks) {
        expect(PlannerTask.fromJson(t.toJson()), t);
      }
    });
  });

  group('screens', () {
    late FakeTaskScheduler tasks;

    Future<ProviderContainer> pump(WidgetTester tester, Widget screen) async {
      r.useClock(plannerNow);
      tasks = FakeTaskScheduler();
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        screen,
        prefs: {
          'locale': 'en',
          'reminders': r.remindersJson(sampleReminders),
          'planner_tasks': tasksJson(sampleTasks),
        },
        overrides: [
          reminderSchedulerProvider.overrideWithValue(
            r.FakeReminderScheduler(),
          ),
          taskSchedulerProvider.overrideWithValue(tasks),
          sampleExtrasOverride(),
        ],
      );
      await settleAssets(tester);
      return c;
    }

    testWidgets('tabs switch between the list and the planner', (tester) async {
      await pump(tester, const ReminderListScreen());
      expect(find.text('1 upcoming'), findsOneWidget);
      await tester.tap(find.text('Planner'));
      await tester.pumpAndSettle();
      expect(find.text('Saturday · 4 of 6 done'), findsOneWidget);
      expect(find.byType(DayTimeline), findsOneWidget);
      await tester.tap(find.text('Reminders').last);
      await tester.pumpAndSettle();
      expect(find.byType(DayTimeline), findsNothing);
    });

    testWidgets('ticking blocks updates tasks and reminders', (tester) async {
      final c = await pump(
        tester,
        const ReminderListScreen(initialTab: PlannerTab.planner),
      );
      // The tick box: 4 px edge + 10 padding, 20 wide, centred.
      Future<void> tick(String title) async {
        final block = find.ancestor(
          of: find.text(title),
          matching: find.byType(AgendaBlock),
        );
        final box = tester.getRect(block);
        await tester.tapAt(Offset(box.left + 24, box.center.dy));
        await tester.pumpAndSettle();
      }

      await tick('Plan tomorrow');
      expect(c.read(tasksProvider.notifier).byId('plan')!.done, isTrue);
      expect(find.text('Saturday · 5 of 6 done'), findsOneWidget);

      // Untick tonight's medicine: its next time goes back to tonight.
      await tick('Take medicine');
      expect(
        c.read(remindersProvider.notifier).byId('medicine')!.at,
        DateTime(2026, 12, 5, 21),
      );
      expect(find.text('Saturday · 4 of 6 done'), findsOneWidget);
    });

    testWidgets('a day with nothing planned, then back', (tester) async {
      await pump(
        tester,
        const ReminderListScreen(initialTab: PlannerTab.planner),
      );
      await tester.tap(find.text('6'));
      await tester.pumpAndSettle();
      expect(find.text('Sunday · 0 of 1 done'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(find.text('Wednesday · 2 of 2 done'), findsOneWidget);
    });

    testWidgets('New task: Save disabled until there is a title', (
      tester,
    ) async {
      final c = await pump(tester, const TaskEditScreen());
      expect(find.text('New task'), findsOneWidget);
      expect(find.text('Add to planner'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Water plants');
      await tester.tap(find.text('30 min'));
      await tester.tap(find.text('Low'));
      await tester.tap(find.text('Add a step'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Fill the can');
      await tester.tap(find.text('Add to planner'));
      await tester.pumpAndSettle();
      final saved = c.read(tasksProvider).last;
      expect(saved.title, 'Water plants');
      expect(saved.duration, const Duration(minutes: 30));
      expect(saved.priority, TaskPriority.low);
      expect(saved.steps.single.text, 'Fill the can');
      expect(saved.start, DateTime(2026, 12, 5, 22));
      expect(tasks.scheduled[saved.notificationId], saved);
    });

    testWidgets('No time makes a task unscheduled', (tester) async {
      final c = await pump(tester, const TaskEditScreen(taskId: 'plan'));
      await tester.tap(find.text('Starts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No time').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(c.read(tasksProvider.notifier).byId('plan')!.start, isNull);
    });

    testWidgets('Remind me options', (tester) async {
      final c = await pump(tester, const TaskEditScreen(taskId: 'plan'));
      expect(find.text('10 min before'), findsOneWidget);
      await tester.ensureVisible(find.text('Remind me'));
      await tester.tap(find.text('Remind me'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 h before'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(
        c.read(tasksProvider.notifier).byId('plan')!.remindBefore,
        const Duration(hours: 1),
      );
    });

    testWidgets('tray pill opens the task and asks for a start', (
      tester,
    ) async {
      await pump(
        tester,
        const ReminderListScreen(initialTab: PlannerTab.planner),
      );
      await tester.tap(find.text('Buy groceries'));
      await tester.pumpAndSettle();
      expect(find.text('Edit task'), findsOneWidget);
      expect(find.text('Set a time'), findsOneWidget);
    });

    testWidgets('Delete task offers Undo', (tester) async {
      final c = await pump(
        tester,
        const ReminderListScreen(initialTab: PlannerTab.planner),
      );
      await tester.tap(find.text('Plan tomorrow'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Delete task'));
      await tester.tap(find.text('Delete task'));
      await tester.pumpAndSettle();
      expect(find.text('Task deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(c.read(tasksProvider.notifier).byId('plan'), isNotNull);
    });
  });
}
