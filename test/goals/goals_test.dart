import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/goals/goal.dart';
import 'package:its_time/modules/goals/goal_edit_screen.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/goals/goals_list_screen.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/drawer_data.dart';
import 'package:its_time/modules/planner/agenda.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/services/profile_service.dart';

import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'sample_goals.dart';

Goal _goal(String id) => sampleGoals.firstWhere((g) => g.id == id);

void main() {
  group('progress', () {
    test('each type per the plan', () {
      expect(goalProgress(_goal('wake'), sampleCheckIns, goalsNow), (5, 7));
      expect(goalProgress(_goal('water'), sampleCheckIns, goalsNow), (5, 8));
      expect(goalProgress(_goal('read'), sampleCheckIns, goalsNow), (4, 7));
      expect(goalProgress(_goal('walk'), sampleCheckIns, goalsNow), (3, 5));
      final once = Goal(
        id: 'once',
        title: 'Renew passport',
        type: GoalType.oneTime,
        date: DateTime(2026, 12, 9),
        createdAt: goalsNow,
      );
      expect(goalProgress(once, const [], goalsNow), (0, 1));
      expect(
        goalProgress(once, [
          GoalCheckIn(goalId: 'once', day: DateTime(2026, 12, 9), value: 1),
        ], goalsNow),
        (1, 1),
      );
    });

    test('weekly target caps at the target', () {
      final checkIns = [
        for (var d = 0; d < 7; d++)
          GoalCheckIn(
            goalId: 'walk',
            day: DateTime(2026, 11, 30 + d),
            value: 1,
          ),
      ];
      expect(goalProgress(_goal('walk'), checkIns, goalsNow), (5, 5));
    });

    test('week card totals and day shares', () {
      final s = weekSummary(sampleGoals, sampleCheckIns, goalsNow);
      expect((s.done, s.planned), (17, 25));
      expect(s.days.length, 7);
      expect(s.days[6], 0); // Sunday hasn't happened.
      expect(s.days[3], 1); // Thursday: everything planned was done.
    });
  });

  group('streak', () {
    test('today counts when done, else from yesterday', () {
      expect(goalStreak(_goal('wake'), sampleCheckIns, goalsNow), 5);
      expect(goalStreak(_goal('read'), sampleCheckIns, goalsNow), 2);
    });

    test('days not planned are skipped', () {
      // Mon, Wed, Fri habit: done Fri 4, Wed 2, Mon 30; Tue/Thu ignored.
      final g = Goal(
        id: 'mwf',
        title: 'Gym',
        weekdays: const {1, 3, 5},
        createdAt: DateTime(2026, 11, 1),
      );
      final checkIns = [
        for (final d in [
          DateTime(2026, 12, 4),
          DateTime(2026, 12, 2),
          DateTime(2026, 11, 30),
        ])
          GoalCheckIn(goalId: 'mwf', day: d, value: 1),
      ];
      expect(goalStreak(g, checkIns, goalsNow), 3);
      // Missing Wednesday breaks it.
      expect(goalStreak(g, [checkIns[0], checkIns[2]], goalsNow), 1);
    });

    test('only daily habits have streaks', () {
      expect(goalStreak(_goal('walk'), sampleCheckIns, goalsNow), 0);
    });
  });

  test('Count it parses number and unit', () {
    expect(parseCount('Drink 8 glasses of water'), (8, 'glasses'));
    expect(parseCount('Read 20 pages'), (20, 'pages'));
    expect(parseCount('Walk'), isNull);
    expect(singularUnit('glasses', 'en'), 'glass');
    expect(singularUnit('pages', 'en'), 'page');
    expect(singularUnit('Gläser', 'de'), 'Gläser');
  });

  test('JSON round trip', () {
    for (final g in sampleGoals) {
      expect(Goal.fromJson(g.toJson()), g);
    }
  });

  group('repository', () {
    late r.FakeReminderScheduler scheduler;
    late ProviderContainer c;
    setUp(() async {
      r.useClock(goalsNow);
      scheduler = r.FakeReminderScheduler();
      final prefs = await fakePrefs(goalPrefs());
      c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          reminderSchedulerProvider.overrideWithValue(scheduler),
        ],
      );
      addTearDown(c.dispose);
    });

    test('Remind me creates a daily reminder; delete removes it', () async {
      final repo = c.read(goalsProvider.notifier);
      await repo.save(_goal('read'));
      final reminders = c.read(remindersProvider);
      expect(reminders.single.goalId, 'read');
      expect(reminders.single.title, 'Read 20 pages');
      expect(reminders.single.repeat, ReminderRepeat.daily);
      expect(reminders.single.at, DateTime(2026, 12, 5, 19, 30));
      expect(scheduler.scheduled.length, 1);

      await repo.delete('read');
      expect(c.read(remindersProvider), isEmpty);
      expect(scheduler.scheduled, isEmpty);
      expect(
        c.read(goalsProvider).checkIns.any((x) => x.goalId == 'read'),
        isFalse,
      );
    });

    test(
      'some weekdays: one weekly reminder per day; Off removes them',
      () async {
        final repo = c.read(goalsProvider.notifier);
        final g = _goal('read').copyWith(weekdays: {1, 3, 5});
        await repo.save(g);
        final reminders = c.read(remindersProvider);
        expect(reminders.length, 3);
        expect(
          reminders.every((x) => x.repeat == ReminderRepeat.weekly),
          isTrue,
        );
        expect(reminders.map((x) => x.at.weekday).toSet(), {1, 3, 5});
        expect(reminders.map((x) => x.notificationId).toSet().length, 3);

        await repo.save(g.copyWith(remindAtMinutes: () => null));
        expect(c.read(remindersProvider), isEmpty);
      },
    );

    test(
      'linked alarm stopped on time checks in; late or snoozed does not',
      () async {
        final repo = c.read(goalsProvider.notifier);
        final sunday = DateTime(2026, 12, 6, 6, 30);
        await repo.onAlarmStopped(
          alarmId: 'alarm-wake',
          scheduledAt: sunday,
          stoppedAt: sunday.add(const Duration(minutes: 10)),
        );
        expect(repo.valueOn('wake', sunday), 0);
        await repo.onAlarmStopped(
          alarmId: 'alarm-wake',
          scheduledAt: sunday,
          stoppedAt: sunday.add(const Duration(seconds: 40)),
        );
        expect(repo.valueOn('wake', sunday), 1);
        // Other alarms don't count.
        await repo.onAlarmStopped(
          alarmId: 'other',
          scheduledAt: DateTime(2026, 11, 30, 6, 30),
          stoppedAt: DateTime(2026, 11, 30, 6, 30),
        );
        expect(repo.valueOn('wake', DateTime(2026, 11, 30)), 0);
      },
    );

    test('goal sessions on the planner; its reminder is not doubled', () async {
      await c.read(goalsProvider.notifier).save(_goal('read'));
      final agenda = c.read(agendaProvider(DateTime(2026, 12, 5)));
      final session = agenda.single;
      expect(session.kind, AgendaKind.goal);
      expect(session.tag, AgendaTag.goal);
      expect(session.start, DateTime(2026, 12, 5, 19, 30));
      expect(session.end, DateTime(2026, 12, 5, 20, 30));
      expect(session.done, isFalse);
      await c.read(goalsProvider.notifier).toggle('read', session.start);
      expect(c.read(agendaProvider(DateTime(2026, 12, 5))).single.done, isTrue);
    });

    test(
      'drawer counts active goals; a finished one-time goal drops out',
      () async {
        expect(c.read(drawerCountsProvider).goals, 4);
        final once = Goal(
          id: 'once',
          title: 'Renew passport',
          type: GoalType.oneTime,
          date: DateTime(2026, 12, 5),
          createdAt: goalsNow,
        );
        final repo = c.read(goalsProvider.notifier);
        await repo.save(once);
        expect(c.read(drawerCountsProvider).goals, 5);
        await repo.toggle('once', DateTime(2026, 12, 5));
        expect(c.read(drawerCountsProvider).goals, 4);
      },
    );
  });

  group('screens', () {
    Future<ProviderContainer> pump(
      WidgetTester tester,
      Widget screen, {
      Map<String, Object>? prefs,
    }) async {
      r.useClock(goalsNow);
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        screen,
        prefs: prefs ?? goalPrefs(),
        overrides: [
          reminderSchedulerProvider.overrideWithValue(
            r.FakeReminderScheduler(),
          ),
          goalAlarmLabelProvider.overrideWith((ref, id) => 'Wake up'),
        ],
      );
      await settleAssets(tester);
      return c;
    }

    testWidgets('list shows rings, streaks and the week card', (tester) async {
      await pump(tester, const GoalsListScreen());
      expect(find.text('4 active'), findsOneWidget);
      expect(find.text('17 of 25'), findsOneWidget);
      for (final s in [
        '5/7',
        '5/8',
        '4/7',
        '3/5',
        '5-day streak',
        '2-day streak',
      ]) {
        expect(find.text(s), findsOneWidget);
      }
      expect(
        find.text('Every day · linked to your Wake up alarm'),
        findsOneWidget,
      );
      expect(find.text('Daily · reminder at 7:30 PM'), findsOneWidget);
      expect(find.text('2 more to hit this week'), findsOneWidget);
    });

    testWidgets('+ 1 glass counts without opening the editor', (tester) async {
      await pump(tester, const GoalsListScreen());
      await tester.tap(find.text('1 glass'));
      await tester.pumpAndSettle();
      expect(find.text('6/8'), findsOneWidget);
      expect(find.text('Today · 6 of 8 glasses'), findsOneWidget);
      expect(find.text('Edit goal'), findsNothing);
    });

    testWidgets('empty state opens New goal', (tester) async {
      await pump(
        tester,
        const GoalsListScreen(),
        prefs: goalPrefs(const [], const []),
      );
      expect(find.text('No goals yet'), findsOneWidget);
      await tester.tap(find.text('Add goal'));
      await tester.pumpAndSettle();
      expect(find.text('New goal'), findsOneWidget);
    });

    testWidgets('New goal: count goal on chosen days', (tester) async {
      final c = await pump(
        tester,
        const GoalEditScreen(),
        prefs: goalPrefs(const [], const []),
      );
      expect(find.text('Save goal'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField).first,
        'Drink 6 cups of tea',
      );
      await tester.pump();
      await tester.tap(find.text('Count it · 6 cups'));
      await tester.pump();
      // Untick Saturday and Sunday.
      await tester.tap(find.bySemanticsLabel('Saturday'));
      await tester.tap(find.bySemanticsLabel('Sunday'));
      await tester.pump();
      await tester.tap(find.text('Save goal'));
      await tester.pumpAndSettle();
      final g = c.read(goalsProvider).goals.single;
      expect(g.kind, GoalKind.count);
      expect(g.target, 6);
      expect(g.unit, 'cups');
      expect(g.unitOne, 'cup');
      expect(g.weekdays, {1, 2, 3, 4, 5});
    });

    testWidgets('Remind me shows the info line; Off hides it', (tester) async {
      await pump(tester, const GoalEditScreen(goalId: 'read'));
      expect(
        find.text('A daily reminder is added to Reminders for you.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Remind me'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Off').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('A daily reminder'), findsNothing);
    });

    testWidgets('Weekly target uses the stepper', (tester) async {
      final c = await pump(tester, const GoalEditScreen(goalId: 'walk'));
      expect(find.text('Times a week'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Increase'));
      await tester.pump();
      await tester.tap(find.text('Save goal'));
      await tester.pumpAndSettle();
      expect(c.read(goalsProvider.notifier).byId('walk')!.target, 6);
    });

    testWidgets('Delete goal offers Undo', (tester) async {
      final c = await pump(tester, const GoalsListScreen());
      await tester.tap(find.text('Walk 30 minutes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete goal'));
      await tester.pumpAndSettle();
      expect(find.text('Goal deleted'), findsOneWidget);
      expect(find.text('3 active'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('3/5'), findsOneWidget);
      expect(
        c.read(goalsProvider).checkIns.where((x) => x.goalId == 'walk').length,
        3,
      );
    });
  });
}
