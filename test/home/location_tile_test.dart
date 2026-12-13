import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/modules/home_screen/bento/location_tile.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/location_alarms/location_search_screen.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';

import '../location/sample_location.dart';
import '../reminders/sample_reminders.dart' show useClock;
import '../test_helpers.dart';
import 'sample_home.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<LocationAlarm>? alarms,
}) async {
  useClock(homeNow);
  await setPhoneSize(tester);
  // Off for pushed screens too (their pulses would never settle).
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final c = await pumpScreen(
    tester,
    stillAnimations(
      const Scaffold(
        body: Padding(padding: EdgeInsets.all(20), child: LocationTile()),
      ),
    ),
    prefs: locationPrefs(alarms),
    overrides: locationOverrides(
      source: FakeLocationSource(initial: GeoFix(fourKmFromHome, homeNow)),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  test('shows the first place switched on, else the first saved', () {
    expect(homeLocationAlarm(sampleLocationAlarms)!.id, 'home');
    final allOff = [
      for (final a in sampleLocationAlarms) a.copyWith(enabled: false),
    ];
    expect(homeLocationAlarm(allOff)!.id, 'home');
    expect(homeLocationAlarm(const []), isNull);
  });

  testWidgets('name, radius and live distance', (tester) async {
    await _pump(tester);
    expect(find.text('Home stop, Adajan'), findsOneWidget);
    expect(find.text('Rings within 300 m · 4.2 km away'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is MiniMapPainter,
      ),
      findsOneWidget,
    );
  });

  testWidgets('the switch toggles the alarm without opening the screen', (
    tester,
  ) async {
    final c = await _pump(tester);
    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    expect(find.byType(LocationListScreen), findsNothing);
    expect(
      c.read(locationAlarmsProvider).firstWhere((a) => a.id == 'home').enabled,
      isFalse,
    );
  });

  testWidgets('tap opens Location alarms', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Home stop, Adajan'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationListScreen), findsOneWidget);
  });

  testWidgets('no places: Add a place opens Search', (tester) async {
    await _pump(tester, alarms: const []);
    expect(find.text('Add a place'), findsOneWidget);
    expect(find.text('Ring when you reach your stop'), findsOneWidget);
    expect(find.byType(AppSwitch), findsNothing);
    await tester.tap(find.text('Add a place'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationSearchScreen), findsOneWidget);
  });
}
