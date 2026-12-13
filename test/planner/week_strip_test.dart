import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/planner/planner_view.dart';

import '../test_helpers.dart';

void main() {
  test('pages map to Mondays and back', () {
    final d = DateTime(2026, 12, 13); // Sunday
    final page = WeekStrip.pageOf(d);
    expect(WeekStrip.mondayOfPage(page), DateTime(2026, 12, 7));
    expect(WeekStrip.pageOf(DateTime(2026, 12, 7)), page);
    expect(WeekStrip.pageOf(DateTime(2026, 12, 14)), page + 1);
  });

  testWidgets('swiping moves a week and keeps the weekday', (tester) async {
    var day = DateTime(2026, 12, 13);
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => WeekStrip(
            day: day,
            onDay: (d) => setState(() => day = d),
          ),
        ),
      ),
    );
    await tester.fling(find.byType(WeekStrip), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(day, DateTime(2026, 12, 20));
    expect(find.text('20'), findsOneWidget);

    await tester.fling(find.byType(WeekStrip), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(day, DateTime(2026, 12, 13));

    // Tapping a day keeps the week.
    await tester.tap(find.text('9'));
    await tester.pumpAndSettle();
    expect(day, DateTime(2026, 12, 9));
  });
}
