import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/home_screen/bento/bento_tiles.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/home_drawer.dart';
import 'package:its_time/modules/quick_add/quick_add_sheet.dart';

import '../reminders/sample_reminders.dart' show useClock;
import '../test_helpers.dart';
import 'sample_home.dart';

Future<void> _pumpHome(
  WidgetTester tester, {
  FakeWeatherSource? weather,
}) async {
  useClock(homeNow);
  await setPhoneSize(tester);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await pumpScreen(
    tester,
    const HomeScreen(),
    prefs: homePrefs(),
    overrides: homeOverrides(weather: weather),
  );
  await tester.pumpAndSettle();
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('greeting: morning 5-11:59, afternoon 12-16:59, else evening', () {
    String at(int h, int m) =>
        AppUtils.greeting(l10n, DateTime(2026, 12, 5, h, m));
    expect(at(4, 59), 'Good evening');
    expect(at(5, 0), 'Good morning');
    expect(at(11, 59), 'Good morning');
    expect(at(12, 0), 'Good afternoon');
    expect(at(16, 59), 'Good afternoon');
    expect(at(17, 0), 'Good evening');
    expect(at(21, 16), 'Good evening');
  });

  testWidgets('top bar and every tile, in order', (tester) async {
    await _pumpHome(tester);
    expect(find.text('Saturday, 5 December'), findsOneWidget);
    expect(find.text('Good evening, Aarav'), findsOneWidget);
    double top(Type t) => tester.getTopLeft(find.byType(t)).dy;
    expect(top(ClockTile), top(WeatherTile));
    expect(top(NextAlarmTile), greaterThan(top(ClockTile)));
    expect(top(FeaturesTile), greaterThan(top(NextAlarmTile)));
    expect(top(LocationTile), greaterThan(top(FeaturesTile)));
    await tester.scrollUntilVisible(find.byType(ReminderTile), 200);
    expect(top(StreakTile), top(ReminderTile));
    expect(top(StreakTile), greaterThan(top(LocationTile)));
    // Gap 10 between the two columns.
    final clock = tester.getRect(find.byType(ClockTile));
    final weather = tester.getRect(find.byType(WeatherTile));
    expect(weather.left - clock.right, 10);
    expect(clock.width, weather.width);
  });

  testWidgets('Menu opens the drawer; Quick add opens the sheet', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.tap(find.bySemanticsLabel('Menu').first);
    await tester.pumpAndSettle();
    expect(find.byType(HomeDrawer), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Quick add').first);
    await tester.pumpAndSettle();
    expect(find.byType(QuickAddSheet), findsOneWidget);
  });

  testWidgets('pull to refresh fetches the weather again', (tester) async {
    final weather = FakeWeatherSource(result: suratWeather(at: homeNow));
    await _pumpHome(tester, weather: weather);
    expect(find.text('Surat'), findsOneWidget);
    final before = weather.calls;
    await tester.fling(find.byType(ClockTile), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(weather.calls, before + 1);
  });
}
