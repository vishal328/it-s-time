import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/home_screen/bento/clock_tile.dart';

import '../test_helpers.dart';

/// A clock the test can move.
DateTime _clock = DateTime(2026, 12, 5, 21, 16, 4);

Future<void> _pumpClock(WidgetTester tester, {bool use24h = false}) async {
  final previous = AppUtils.now;
  AppUtils.now = () => _clock;
  addTearDown(() => AppUtils.now = previous);
  await pumpScreen(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24h),
        child: const Scaffold(
          body: Center(child: SizedBox(width: 175, child: ClockTile())),
        ),
      ),
    ),
  );
}

/// The colon's colour alpha in the digital time.
double _colonAlpha(WidgetTester tester) {
  final rich = tester.widget<RichText>(
    find.descendant(
      of: find.byType(ClockTile),
      matching: find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains(':'),
      ),
    ),
  );
  late double alpha;
  rich.text.visitChildren((span) {
    if (span is TextSpan && span.text == ':') alpha = span.style!.color!.a;
    return true;
  });
  return alpha;
}

void main() {
  setUp(() => _clock = DateTime(2026, 12, 5, 21, 16, 4));

  testWidgets('digital time with PM; reads the time to screen readers', (
    tester,
  ) async {
    await _pumpClock(tester);
    expect(find.text('PM'), findsOneWidget);
    expect(find.bySemanticsLabel('9:16 PM'), findsOneWidget);
  });

  testWidgets('ticks on the second; the colon blinks', (tester) async {
    await _pumpClock(tester);
    expect(_colonAlpha(tester), 1);
    _clock = _clock.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(_colonAlpha(tester), 0);
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<AnalogClockPainter>()
        .single;
    expect(painter.time.second, 5);
    _clock = _clock.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(_colonAlpha(tester), 1);
  });

  testWidgets('reduced motion: the colon stays', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    _clock = DateTime(2026, 12, 5, 21, 16, 5);
    await _pumpClock(tester);
    expect(_colonAlpha(tester), 1);
  });

  testWidgets('24-hour phone: 21:16, no AM/PM', (tester) async {
    await _pumpClock(tester, use24h: true);
    expect(find.text('PM'), findsNothing);
    expect(find.bySemanticsLabel('21:16'), findsOneWidget);
  });
}
