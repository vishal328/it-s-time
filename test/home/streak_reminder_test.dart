import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/goals/goals_list_screen.dart';
import 'package:its_time/modules/home_screen/bento/bento_tile.dart';
import 'package:its_time/modules/home_screen/bento/streak_reminder_tiles.dart';
import 'package:its_time/modules/reminders/reminder_edit_screen.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';

import '../goals/sample_goals.dart';
import '../reminders/sample_reminders.dart';
import '../test_helpers.dart';
import 'sample_home.dart';

Future<void> _pump(WidgetTester tester, Map<String, Object> prefs) async {
  useClock(homeNow);
  await setPhoneSize(tester);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await pumpScreen(
    tester,
    const Scaffold(
      body: Padding(
        padding: EdgeInsets.all(20),
        child: BentoRow(left: StreakTile(), right: ReminderTile()),
      ),
    ),
    prefs: prefs,
  );
  await tester.pumpAndSettle();
}

Map<String, Object> _samplePrefs() => {
  ...goalPrefs(),
  'reminders': remindersJson(sampleReminders),
};

void main() {
  test('streak: the best current streak and its week', () {
    final s = homeStreak(
      GoalsState(goals: sampleGoals, checkIns: sampleCheckIns),
      homeNow,
    );
    expect(s.days, 5);
    expect(s.week, [false, true, true, true, true, true, false]);
    expect(homeStreak(const GoalsState(), homeNow).days, 0);
  });

  test('reminder: next still to come; left skips done and overdue', () {
    final r = homeReminder(sampleReminders, homeNow);
    expect(r.next!.id, 'bill');
    expect(r.at, DateTime(2026, 12, 6, 10));
    expect(r.left, 2);
    expect(homeReminder(const [], homeNow).next, isNull);
  });

  testWidgets('both tiles with the sample data', (tester) async {
    await _pump(tester, _samplePrefs());
    expect(find.text('Streak'), findsOneWidget);
    expect(find.text('5 days'), findsOneWidget);
    expect(find.text('Pay electricity bill'), findsOneWidget);
    expect(find.text('Tomorrow, 10:00 AM'), findsOneWidget);
    expect(find.text('2 left'), findsOneWidget);
    // Small tiles are at least 150 tall and the same height.
    final a = tester.getSize(find.byType(StreakTile));
    final b = tester.getSize(find.byType(ReminderTile));
    expect(a.height, greaterThanOrEqualTo(150));
    expect(a.height, b.height);
  });

  testWidgets('streak opens Goals, reminder opens Reminders', (tester) async {
    await _pump(tester, _samplePrefs());
    await tester.tap(find.byType(StreakTile));
    await tester.pumpAndSettle();
    expect(find.byType(GoalsListScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(GoalsListScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ReminderTile));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderListScreen), findsOneWidget);
  });

  testWidgets('no reminders: tap adds one', (tester) async {
    await _pump(tester, const {'locale': 'en'});
    expect(find.text('0 days'), findsOneWidget);
    expect(find.text('No reminders'), findsOneWidget);
    expect(find.text('Tap to add one'), findsOneWidget);
    await tester.tap(find.byType(ReminderTile));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderEditScreen), findsOneWidget);
  });
}
