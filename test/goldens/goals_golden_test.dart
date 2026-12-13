@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/goals/goal_edit_screen.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/goals/goals_list_screen.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';

import '../goals/sample_goals.dart';
import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// "Goals and task planner" row: GoalsList with the design's four goals
/// and the week card, and GoalEdit, light and dark.
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  final screens = <String, Widget>{
    'GoalsList': const GoalsListScreen(),
    'GoalEdit': const GoalEditScreen(goalId: 'read'),
  };
  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      final name = '${dark ? 'dark_' : ''}${e.key}';
      testWidgets(name, (tester) async {
        r.useClock(goalsNow);
        enableShadows();
        await setPhoneSize(tester);
        await pumpScreen(
          tester,
          e.value,
          prefs: goalPrefs(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          overrides: [
            reminderSchedulerProvider.overrideWithValue(
              r.FakeReminderScheduler(),
            ),
            goalAlarmLabelProvider.overrideWith((ref, id) => 'Wake up'),
          ],
        );
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}
