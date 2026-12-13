@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/reminders/reminder_edit_screen.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';

import '../reminders/sample_reminders.dart';
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// "Reminders" row: ReminderList and ReminderEdit with the design's
/// reminders on Saturday 5 December at noon, light and dark.
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  final screens = <String, Widget>{
    'ReminderList': const ReminderListScreen(),
    'ReminderEdit': const ReminderEditScreen(reminderId: 'call'),
    'ReminderNew': const ReminderEditScreen(),
  };
  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      final name = '${dark ? 'dark_' : ''}${e.key}';
      testWidgets(name, (tester) async {
        useClock(designNow);
        enableShadows();
        await setPhoneSize(tester);
        await pumpScreen(
          tester,
          e.value,
          prefs: {'locale': 'en', 'reminders': remindersJson(sampleReminders)},
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          overrides: [
            reminderSchedulerProvider.overrideWithValue(
              FakeReminderScheduler(),
            ),
          ],
        );
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}
