import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/alarms/alarm_edit_screen.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/home_screen/bento/next_alarm_tile.dart';

import '../alarms/sample_alarms.dart';
import '../reminders/sample_reminders.dart' show useClock;
import '../test_helpers.dart';
import 'sample_home.dart';

Future<void> _pump(WidgetTester tester, {bool empty = false}) async {
  useClock(homeNow);
  await setPhoneSize(tester);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await pumpScreen(
    tester,
    const Scaffold(
      body: Padding(padding: EdgeInsets.all(20), child: NextAlarmTile()),
    ),
    prefs: alarmPrefs(empty ? const [] : [sampleAlarms.first]),
    overrides: AlarmFakes().overrides,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('segments: the last 8 hours before the alarm', () {
    final at = DateTime(2026, 12, 6, 6, 30);
    test('none before the window', () {
      expect(alarmSegmentsFilled(DateTime(2026, 12, 5, 21, 16), at), 0);
      expect(alarmSegmentsFilled(DateTime(2026, 12, 5, 22, 30), at), 0);
    });
    test('one per whole hour gone', () {
      expect(alarmSegmentsFilled(DateTime(2026, 12, 5, 23, 29), at), 0);
      expect(alarmSegmentsFilled(DateTime(2026, 12, 5, 23, 30), at), 1);
      expect(alarmSegmentsFilled(DateTime(2026, 12, 6, 0, 45), at), 2);
      expect(alarmSegmentsFilled(DateTime(2026, 12, 6, 6, 29), at), 7);
      expect(alarmSegmentsFilled(at, at), 8);
    });
  });

  testWidgets('label, time, segments, rings in and repeat', (tester) async {
    await _pump(tester);
    expect(find.text('Next alarm · Wake up'), findsOneWidget);
    expect(find.text('6:30'), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    expect(find.text('Rings in 9 h 14 min · Every day'), findsOneWidget);
    expect(find.byType(AlarmSegments), findsOneWidget);
  });

  testWidgets('tap opens Alarms', (tester) async {
    await _pump(tester);
    await tester.tap(find.byType(NextAlarmTile));
    await tester.pumpAndSettle();
    expect(find.byType(AlarmListScreen), findsOneWidget);
  });

  testWidgets('no alarm on: Add alarm opens New alarm', (tester) async {
    await _pump(tester, empty: true);
    expect(find.text('No alarm set'), findsOneWidget);
    expect(find.text('Add alarm'), findsOneWidget);
    expect(find.byType(AlarmSegments), findsNothing);
    await tester.tap(find.byType(NextAlarmTile));
    await tester.pumpAndSettle();
    expect(find.byType(AlarmEditScreen), findsOneWidget);
  });
}
