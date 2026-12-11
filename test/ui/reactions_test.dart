import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/ui/reactions.dart';

import '../helpers.dart';

Widget _heart(bool liked) => themed(
  Center(
    child: LikeHeart(liked: liked, color: Colors.grey, likedColor: Colors.red),
  ),
);

void main() {
  testWidgets('a like pops the heart with a burst; an unlike is quiet', (tester) async {
    await tester.pumpWidget(_heart(false));
    await tester.pumpWidget(_heart(true));
    await tester.pump(const Duration(milliseconds: 200));
    // Mid-pop: bigger than resting, and the burst is drawn.
    final scale = tester.widget<Transform>(find.descendant(of: find.byType(LikeHeart), matching: find.byType(Transform)).last);
    expect(scale.transform.getMaxScaleOnAxis(), greaterThan(1.0));
    expect(find.descendant(of: find.byType(LikeHeart), matching: find.byType(CustomPaint)), findsWidgets);
    await tester.pumpAndSettle();
    await tester.pumpWidget(_heart(false));
    await tester.pump(const Duration(milliseconds: 200));
    final rest = tester.widget<Transform>(find.descendant(of: find.byType(LikeHeart), matching: find.byType(Transform)).last);
    expect(rest.transform.getMaxScaleOnAxis(), 1.0);
  });

  testWidgets('the hand waves while waving is on and comes to rest after', (tester) async {
    Widget hand(bool on) => themed(Center(child: WaveHand(waving: on)));
    double angle() {
      final t = tester.widget<Transform>(find.descendant(of: find.byType(WaveHand), matching: find.byType(Transform)));
      return t.transform.storage[1].abs();
    }

    await tester.pumpWidget(hand(false));
    expect(angle(), 0);
    await tester.pumpWidget(hand(true));
    await tester.pump(const Duration(milliseconds: 110));
    expect(angle(), greaterThan(.1));
    await tester.pumpWidget(hand(false));
    await tester.pumpAndSettle();
    expect(angle(), 0);
  });
}
