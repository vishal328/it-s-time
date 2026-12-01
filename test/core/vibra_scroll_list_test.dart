import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/ui/vibra_scroll_list.dart';

void main() {
  testWidgets('the empty widget sits in the middle of the space under the header', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: VibraScrollList(
          bottom: 100,
          empty: SizedBox(key: Key('empty'), width: 50, height: 50),
          children: [SizedBox(height: 200)],
        ),
      ),
    );
    // Free space is 200..700 (800 minus the bottom 100), so its middle is 450.
    expect(tester.getCenter(find.byKey(const Key('empty'))).dy, 450);
  });
}
