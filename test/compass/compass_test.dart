import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/compass/compass_math.dart';
import 'package:its_time/modules/compass/compass_screen.dart';
import 'package:its_time/modules/compass/compass_sources.dart';

import '../test_helpers.dart';
import 'compass_fakes.dart';

void main() {
  group('maths', () {
    final l = lookupAppLocalizations(const Locale('en'));

    test('8 sectors of 45°, N is 337.5–22.5', () {
      expect(CompassMath.direction(l, 0), 'North');
      expect(CompassMath.direction(l, 22.4), 'North');
      expect(CompassMath.direction(l, 337.5), 'North');
      expect(CompassMath.direction(l, 337.4), 'North-west');
      expect(CompassMath.direction(l, 22.5), 'North-east');
      expect(CompassMath.direction(l, 132), 'South-east');
      expect(CompassMath.direction(l, 180), 'South');
      expect(CompassMath.direction(l, 225), 'South-west');
      expect(CompassMath.direction(l, 270), 'West');
      expect(CompassMath.direction(l, 90), 'East');
    });

    test('degrees round, 360 shows as 0', () {
      expect(CompassMath.degrees(131.6), 132);
      expect(CompassMath.degrees(359.7), 0);
      expect(CompassMath.degrees(-10), 350);
    });

    test('smoothing goes the short way round', () {
      expect(CompassMath.delta(350, 10), 20);
      expect(CompassMath.delta(10, 350), -20);
      expect(CompassMath.smooth(350, 10), closeTo(353, 1e-9));
      expect(CompassMath.smooth(10, 350), closeTo(7, 1e-9));
      expect(CompassMath.smooth(100, 200), closeTo(115, 1e-9));
    });

    test('coordinates with N/S and E/W', () {
      expect(CompassMath.coordinates(21.1702, 72.8311), '21.17° N, 72.83° E');
      expect(
        CompassMath.coordinates(-33.8688, -151.2093),
        '33.87° S, 151.21° W',
      );
    });

    test('accuracy levels', () {
      expect(accuracyLevel(10, hasHeading: true), CompassAccuracy.high);
      expect(accuracyLevel(15, hasHeading: true), CompassAccuracy.high);
      expect(accuracyLevel(30, hasHeading: true), CompassAccuracy.medium);
      expect(accuracyLevel(31, hasHeading: true), CompassAccuracy.low);
      expect(accuracyLevel(null, hasHeading: true), CompassAccuracy.high);
      expect(accuracyLevel(null, hasHeading: false), isNull);
    });
  });

  group('screen', () {
    testWidgets('shows heading, direction, dial label, location, accuracy', (
      tester,
    ) async {
      final compass = fakeCompass();
      addTearDown(compass.close);
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const CompassScreen(),
        overrides: [
          compassStreamProvider.overrideWithValue(compass.stream),
          compassLocationProvider.overrideWithValue(FakeLocation()),
        ],
      );
      expect(find.text('Compass'), findsOneWidget);
      expect(find.text('—°'), findsOneWidget);

      compass.add(const CompassReading(heading: 132, accuracy: 10));
      await tester.pumpAndSettle();
      expect(find.text('132°'), findsOneWidget);
      expect(find.text('South-east'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Compass dial pointing South-east, 132 degrees'),
        findsOneWidget,
      );
      expect(find.text('21.17° N, 72.83° E'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
      expect(
        find.text(
          'Hold your phone flat. Move it in a figure-eight to calibrate.',
        ),
        findsOneWidget,
      );

      compass.add(const CompassReading(heading: 132, accuracy: 25));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Medium'), findsOneWidget);
      compass.add(const CompassReading(heading: 132, accuracy: 45));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Low'), findsOneWidget);
    });

    testWidgets('heading is smoothed (alpha 0.15)', (tester) async {
      final compass = fakeCompass();
      addTearDown(compass.close);
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const CompassScreen(),
        overrides: [
          compassStreamProvider.overrideWithValue(compass.stream),
          compassLocationProvider.overrideWithValue(FakeLocation()),
        ],
      );
      final start = AppUtils.now();
      var now = start;
      AppUtils.now = () => now;
      addTearDown(() => AppUtils.now = () => start);

      compass.add(const CompassReading(heading: 100));
      await tester.pump();
      await tester.pump();
      expect(find.text('100°'), findsOneWidget);

      // 100 → 200 moves 15% of the way (115); the text waits 100 ms.
      compass.add(const CompassReading(heading: 200));
      await tester.pump();
      await tester.pump();
      expect(find.text('100°'), findsOneWidget);

      now = start.add(const Duration(milliseconds: 100));
      compass.add(const CompassReading(heading: 200));
      await tester.pump();
      await tester.pump();
      // 115 + (200 - 115) × 0.15 = 127.75.
      expect(find.text('128°'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('no permission: "Allow location" asks, then shows it', (
      tester,
    ) async {
      final compass = fakeCompass();
      addTearDown(compass.close);
      final loc = FakeLocation(allowed: false);
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const CompassScreen(),
        overrides: [
          compassStreamProvider.overrideWithValue(compass.stream),
          compassLocationProvider.overrideWithValue(loc),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Allow location'), findsOneWidget);
      await tester.tap(find.text('Allow location'));
      await tester.pumpAndSettle();
      expect(loc.requests, 1);
      expect(find.text('21.17° N, 72.83° E'), findsOneWidget);
    });

    testWidgets('no compass sensor', (tester) async {
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const CompassScreen(),
        overrides: [
          compassStreamProvider.overrideWithValue(null),
          compassLocationProvider.overrideWithValue(FakeLocation()),
        ],
      );
      expect(find.text('No compass on this phone'), findsOneWidget);
      expect(
        find.text("This phone doesn't have the sensor the compass needs."),
        findsOneWidget,
      );
    });
  });
}
