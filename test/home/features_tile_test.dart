import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/compass/compass_screen.dart';
import 'package:its_time/modules/home_screen/bento/features_tile.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/notes/notes_list_screen.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/modules/stopwatch/stopwatch_screen.dart';

import '../alarms/sample_alarms.dart';
import '../reminders/sample_reminders.dart' show useClock;
import '../test_helpers.dart';
import 'sample_home.dart';

void main() {
  final routes = <String, Type>{
    'Alarms': AlarmListScreen,
    'Location': LocationListScreen,
    'Reminders': ReminderListScreen,
    'Notes': NotesListScreen,
    'Compass': CompassScreen,
    'Stopwatch': StopwatchScreen,
  };

  testWidgets('six features with icons and labels', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      const Scaffold(
        body: Padding(padding: EdgeInsets.all(20), child: FeaturesTile()),
      ),
    );
    for (final label in routes.keys) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
  });

  for (final e in routes.entries) {
    testWidgets('${e.key} opens its screen', (tester) async {
      useClock(homeNow);
      await setPhoneSize(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpScreen(
        tester,
        const Scaffold(
          body: Padding(padding: EdgeInsets.all(20), child: FeaturesTile()),
        ),
        overrides: AlarmFakes().overrides,
      );
      await tester.tap(find.bySemanticsLabel(e.key));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(e.value), findsOneWidget);
    });
  }
}
