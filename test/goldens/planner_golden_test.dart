@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/modules/planner/task_edit_screen.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';

import '../planner/sample_planner.dart';
import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// "Goals and task planner" row: ReminderPlanner with the design's day
/// (now 9:16 PM) and TaskAdd, light and dark.
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  final screens = <String, Widget>{
    'ReminderPlanner': const ReminderListScreen(initialTab: PlannerTab.planner),
    'TaskAdd': const TaskEditScreen(taskId: 'slides'),
  };
  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      final name = '${dark ? 'dark_' : ''}${e.key}';
      testWidgets(name, (tester) async {
        r.useClock(plannerNow);
        enableShadows();
        await setPhoneSize(tester);
        await pumpScreen(
          tester,
          e.value,
          prefs: {
            'locale': 'en',
            'reminders': r.remindersJson(sampleReminders),
            'planner_tasks': tasksJson(sampleTasks),
          },
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          overrides: [
            reminderSchedulerProvider.overrideWithValue(
              r.FakeReminderScheduler(),
            ),
            taskSchedulerProvider.overrideWithValue(FakeTaskScheduler()),
            sampleExtrasOverride(),
          ],
        );
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}
