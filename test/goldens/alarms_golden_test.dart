import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/alarms/alarm_edit_screen.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/alarms/alarm_ring_screen.dart';
import 'package:its_time/modules/alarms/alarm_sound_screen.dart';

import '../alarms/sample_alarms.dart';
import '../location/sample_location.dart' show stillAnimations;
import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// Design row "Alarm": AlarmList, AlarmEdit, AlarmSound, AlarmSaved and
/// AlarmRinging, light and dark.
void main() {
  final chosen = AlarmSound.initial
      .withSong(morningVibes)
      .copyWith(startMs: 45000);
  final screens = <String, (Widget, DateTime)>{
    'AlarmList': (const AlarmListScreen(), alarmNow),
    'AlarmEdit': (const AlarmEditScreen(), alarmNow),
    'AlarmSound': (AlarmSoundScreen(initial: chosen), alarmNow),
    'AlarmSaved': (const AlarmListScreen(), alarmNow),
    'AlarmRinging': (
      AlarmRingScreen(notificationId: sampleAlarms.first.notificationId),
      DateTime(2026, 12, 6, 6, 30),
    ),
  };

  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      final name = '${dark ? 'dark_' : ''}${e.key}';
      testWidgets(name, (tester) async {
        r.useClock(e.value.$2);
        enableShadows();
        await setPhoneSize(tester);
        final fakes = AlarmFakes();
        final c = await pumpScreen(
          tester,
          stillAnimations(e.value.$1),
          prefs: alarmPrefs(sampleAlarms, [morningVibes, lofi]),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          overrides: fakes.overrides,
        );
        if (e.key == 'AlarmSaved') {
          c
              .read(alarmSavedProvider.notifier)
              .show(AlarmSavedEvent(sampleAlarms.first));
          await tester.pump();
        }
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}
