import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/stopwatch/stopwatch_controller.dart';
import 'package:its_time/modules/stopwatch/stopwatch_screen.dart';
import 'package:its_time/services/profile_service.dart';

import '../test_helpers.dart';

Duration ms(int v) => Duration(milliseconds: v);

/// The design's running state: 01:24.37, laps 00:23.10 / 00:21.85 /
/// 00:21.40, relative to the test clock.
String runningSample() => jsonEncode(
  StopwatchState(
    startedAt: AppUtils.now().subtract(ms(84370)),
    lapTotals: [ms(23100), ms(44950), ms(66350)],
  ).toJson(),
);

void main() {
  group('helpers', () {
    test('format mm:ss.cc, and h:mm:ss.cc from one hour', () {
      expect(formatStopwatch(Duration.zero), '00:00.00');
      expect(formatStopwatch(ms(84379)), '01:24.37');
      expect(formatStopwatch(ms(59999)), '00:59.99');
      expect(
        formatStopwatch(const Duration(hours: 1, seconds: 5)),
        '1:00:05.00',
      );
      expect(
        formatStopwatch(
          const Duration(hours: 12, minutes: 3, milliseconds: 70),
        ),
        '12:03:00.07',
      );
    });

    test('laps newest first with lap and total', () {
      final s = StopwatchState(
        accumulated: ms(84370),
        lapTotals: [ms(23100), ms(44950), ms(66350)],
      );
      expect(s.laps.map((l) => l.number), [3, 2, 1]);
      expect(s.laps.map((l) => l.lap), [ms(21400), ms(21850), ms(23100)]);
      expect(s.laps.first.total, ms(66350));
      expect(s.currentLap(), ms(18020));
      expect(s.currentLapNumber, 4);
    });

    test('fastest and slowest (design: Lap 3 fastest, Lap 1 slowest)', () {
      final s = StopwatchState(lapTotals: [ms(23100), ms(44950), ms(66350)]);
      final m = fastestSlowest(s.laps);
      expect(m.fastest, 3);
      expect(m.slowest, 1);
    });

    test('fewer than two laps, or all equal: no marks; ties earliest wins', () {
      expect(
        fastestSlowest(StopwatchState(lapTotals: [ms(1000)]).laps).fastest,
        isNull,
      );
      final equal = StopwatchState(lapTotals: [ms(1000), ms(2000)]).laps;
      expect(fastestSlowest(equal).fastest, isNull);
      // Laps: 1 s, 2 s, 1 s, 2 s → fastest Lap 1, slowest Lap 2.
      final ties = StopwatchState(
        lapTotals: [ms(1000), ms(3000), ms(4000), ms(6000)],
      ).laps;
      final m = fastestSlowest(ties);
      expect(m.fastest, 1);
      expect(m.slowest, 2);
    });
  });

  group('controller', () {
    test(
      'start, lap, pause, resume, reset; keeps counting by wall clock',
      () async {
        final prefs = await fakePrefs();
        final start = AppUtils.now();
        var now = start;
        AppUtils.now = () => now;
        addTearDown(() => AppUtils.now = () => start);
        final c = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(c.dispose);
        final sw = c.read(stopwatchProvider.notifier);

        expect(c.read(stopwatchProvider).atZero, isTrue);
        sw.start();
        now = start.add(ms(1500));
        sw.lap();
        now = start.add(ms(4000));
        expect(c.read(stopwatchProvider).elapsed(), ms(4000));
        sw.pause();
        now = start.add(ms(10000));
        expect(c.read(stopwatchProvider).elapsed(), ms(4000));
        expect(c.read(stopwatchProvider).paused, isTrue);
        sw.resume();
        now = start.add(ms(11000));
        expect(c.read(stopwatchProvider).elapsed(), ms(5000));

        // "Closed app": a new container reads the saved state and the time
        // has kept going.
        final c2 = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(c2.dispose);
        now = start.add(ms(20000));
        expect(c2.read(stopwatchProvider).elapsed(), ms(14000));
        expect(c2.read(stopwatchProvider).laps.single.lap, ms(1500));

        sw.reset();
        expect(c.read(stopwatchProvider).atZero, isTrue);
        expect(c.read(stopwatchProvider).laps, isEmpty);
      },
    );
  });

  group('screen', () {
    testWidgets('ready: zero, tip, Reset disabled, Start', (tester) async {
      await setPhoneSize(tester);
      await pumpScreen(tester, const StopwatchScreen());
      expect(find.text('Stopwatch'), findsOneWidget);
      expect(find.text('00:00.00'), findsOneWidget);
      expect(find.text('Ready when you are'), findsOneWidget);
      expect(find.bySemanticsLabel('Stopwatch at zero'), findsOneWidget);
      expect(find.textContaining('Tap Lap while it runs'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('buttons follow the controller; Reset clears laps', (
      tester,
    ) async {
      final start = AppUtils.now();
      var now = start;
      AppUtils.now = () => now;
      addTearDown(() => AppUtils.now = () => start);
      await setPhoneSize(tester);
      await pumpScreen(tester, const StopwatchScreen());

      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(find.text('Lap'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      // No laps yet: the tip stays.
      expect(find.textContaining('Tap Lap while it runs'), findsOneWidget);

      now = start.add(ms(12340));
      await tester.pump();
      expect(find.text('00:12.34'), findsOneWidget);
      expect(find.text('Lap 1 · 00:12.34'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Stopwatch running, 12 seconds'),
        findsOneWidget,
      );

      await tester.tap(find.text('Lap'));
      await tester.pump();
      expect(find.text('Lap 1'), findsOneWidget);
      expect(find.text('Lap 2 · 00:00.00'), findsOneWidget);
      expect(find.textContaining('Tap Lap while it runs'), findsNothing);

      await tester.tap(find.text('Pause'));
      await tester.pump();
      expect(find.text('Resume'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);

      await tester.tap(find.text('Resume'));
      await tester.pump();
      expect(find.text('Pause'), findsOneWidget);
      await tester.tap(find.text('Pause'));
      await tester.pump();

      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(find.text('00:00.00'), findsOneWidget);
      expect(find.text('Lap 1'), findsNothing);
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('running sample: laps, Fastest and Slowest', (tester) async {
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const StopwatchScreen(),
        prefs: {'locale': 'en', 'stopwatch': runningSample()},
      );
      await tester.pump();
      expect(find.text('01:24.37'), findsOneWidget);
      expect(find.text('Lap 4 · 00:18.02'), findsOneWidget);
      expect(find.text('Fastest'), findsOneWidget);
      expect(find.text('Slowest'), findsOneWidget);
      expect(find.text('00:21.40'), findsOneWidget);
      expect(find.text('01:06.35'), findsOneWidget);
      expect(find.text('00:23.10'), findsNWidgets(2));
      expect(
        find.bySemanticsLabel('Stopwatch running, 1 minute 24 seconds'),
        findsOneWidget,
      );
    });
  });
}
