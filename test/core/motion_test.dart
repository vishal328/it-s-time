// The motion helpers: Pressable dips while pressed and comes back, never on a scroll; Entrance rows
// rise in only right after their list appears; FadeSwitch keeps one state after the switch; all of
// them simply show under "remove animations".
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/ui/entrance.dart';
import 'package:vibra_app/core/ui/pressable.dart';

Widget _app(Widget child, {bool reduced = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Scaffold(body: Center(child: child)),
  ),
);

double _scale(WidgetTester tester) => tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

void main() {
  testWidgets('Pressable dips while held and springs back on release', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        GestureDetector(
          onTap: () => taps++,
          // A painted box, as every real button and row is (an empty SizedBox is not hit at all).
          child: const Pressable(
            child: ColoredBox(color: Color(0xFFEDE9FE), child: SizedBox(width: 100, height: 50)),
          ),
        ),
      ),
    );
    final g = await tester.startGesture(tester.getCenter(find.byType(Pressable)));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(_scale(tester), .96);
    await g.up();
    await tester.pump();
    expect(_scale(tester), 1);
    await tester.pumpAndSettle();
    expect(taps, 1, reason: 'the tap still reaches the child');
  });

  testWidgets('Pressable does not press when the finger starts scrolling', (tester) async {
    await tester.pumpWidget(_app(const Pressable(child: SizedBox(width: 100, height: 50))));
    final g = await tester.startGesture(tester.getCenter(find.byType(Pressable)));
    await g.moveBy(const Offset(0, kTouchSlop + 4));
    await tester.pump(const Duration(milliseconds: 80));
    expect(_scale(tester), 1);
    await g.up();
  });

  testWidgets('Pressable is just its child under remove animations', (tester) async {
    await tester.pumpWidget(_app(const Pressable(child: SizedBox(width: 100, height: 50)), reduced: true));
    expect(find.byType(AnimatedScale), findsNothing);
  });

  testWidgets('Entrance rows fade in after the list appears, and later rows just show', (tester) async {
    await tester.pumpWidget(
      _app(
        const EntranceGroup(
          child: Column(
            children: [
              Entrance(index: 0, child: Text('first')),
              Entrance(index: Entrance.maxAnimated, child: Text('far down')),
            ],
          ),
        ),
      ),
    );
    final first = find.ancestor(of: find.text('first'), matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(first).opacity, lessThan(1));
    expect(find.ancestor(of: find.text('far down'), matching: find.byType(Opacity)), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(first).opacity, 1);
  });

  testWidgets('FadeSwitch crossfades and then keeps only the new state', (tester) async {
    Widget at(String s) => _app(FadeSwitch(state: s, child: Text(s)));
    await tester.pumpWidget(at('loading'));
    await tester.pumpWidget(at('list'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('loading'), findsOneWidget, reason: 'still fading out');
    await tester.pumpAndSettle();
    expect(find.text('loading'), findsNothing);
    expect(find.text('list'), findsOneWidget);
  });
}
