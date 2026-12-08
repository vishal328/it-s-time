// iPhone look and feel. Done when: on iOS a screen swipes back from anywhere (not only the edge), a
// short drag springs back, PopScope still blocks it; the dock, sheets and round buttons are Liquid
// Glass on iOS and solid on Android; dragging along the dock selects the tab under the finger.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/app.dart';
import 'package:vibra_app/core/ui/vibra_icons.dart';
import 'package:vibra_app/core/ui/vibra_round_button.dart';
import 'package:vibra_app/core/ui/vibra_sheet.dart';
import 'package:vibra_app/core/ui/vibra_tab_bar.dart';

Widget app(TargetPlatform platform, {required Widget home}) => MaterialApp(
  theme: vibraThemeFor(Brightness.light).copyWith(platform: platform),
  home: home,
);

/// A first screen with a button that opens a second one (optionally guarded by PopScope).
Widget twoScreens(TargetPlatform platform, {bool canPop = true}) => app(
  platform,
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PopScope(
                canPop: canPop,
                child: const Scaffold(body: Center(child: Text('second'))),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ),
);

Future<void> swipe(WidgetTester tester, {required double fromX, required double dx}) async {
  final g = await tester.startGesture(Offset(fromX, 400));
  for (var i = 0; i < 10; i++) {
    await g.moveBy(Offset(dx / 10, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await tester.pumpAndSettle();
}

int glassLayers(WidgetTester tester) =>
    tester.widgetList<BackdropFilter>(find.byType(BackdropFilter)).where((b) => b.filter is ImageFilter).length;

void main() {
  testWidgets('iOS: swipe back from the middle of the screen', (tester) async {
    await tester.pumpWidget(twoScreens(TargetPlatform.iOS));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);

    await swipe(tester, fromX: 200, dx: 60); // a short drag springs back
    expect(find.text('second'), findsOneWidget);

    await swipe(tester, fromX: 200, dx: 500); // past halfway (the test screen is 800 wide) goes back
    expect(find.text('second'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('iOS: PopScope still blocks the swipe', (tester) async {
    await tester.pumpWidget(twoScreens(TargetPlatform.iOS, canPop: false));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await swipe(tester, fromX: 200, dx: 500);
    expect(find.text('second'), findsOneWidget);
  });

  testWidgets('Android: no swipe from the middle (system back instead)', (tester) async {
    await tester.pumpWidget(twoScreens(TargetPlatform.android));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await swipe(tester, fromX: 200, dx: 500);
    expect(find.text('second'), findsOneWidget);
  });

  Widget dock(TargetPlatform platform, ValueChanged<int> onTap, int index) => app(
    platform,
    home: Scaffold(
      body: const SizedBox.expand(),
      bottomNavigationBar: VibraTabBar(
        currentIndex: index,
        onTap: onTap,
        tabs: const [
          VibraTab(label: 'Home', icon: VIcon(VIcons.home)),
          VibraTab(label: 'Explore', icon: VIcon(VIcons.compass)),
          VibraTab(label: 'Chat', icon: VIcon(VIcons.chat)),
          VibraTab(label: 'Me', icon: VIcon(VIcons.user)),
        ],
      ),
    ),
  );

  testWidgets('the dock is glass on iOS and solid on Android', (tester) async {
    await tester.pumpWidget(dock(TargetPlatform.iOS, (_) {}, 0));
    expect(glassLayers(tester), 1);
    await tester.pumpWidget(dock(TargetPlatform.android, (_) {}, 0));
    await tester.pumpAndSettle(); // the theme change animates
    expect(glassLayers(tester), 0);
  });

  testWidgets('dragging along the dock selects the tab under the finger', (tester) async {
    var index = 0;
    await tester.pumpWidget(StatefulBuilder(builder: (_, set) => dock(TargetPlatform.iOS, (i) => set(() => index = i), index)));
    final bar = tester.getRect(find.byType(VibraTabBar));
    final g = await tester.startGesture(Offset(bar.left + 60, bar.center.dy));
    for (var i = 0; i < 12; i++) {
      await g.moveBy(Offset((bar.width * .5) / 12, 0)); // about two tabs to the right
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(index, 2);
    expect(find.text('Chat'), findsOneWidget);
  });

  testWidgets('sheets and round buttons are glass on iOS', (tester) async {
    await tester.pumpWidget(
      app(
        TargetPlatform.iOS,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: VibraRoundButton(
                icon: VIcons.bell,
                label: 'Alerts',
                onTap: () => showVibraSheet<void>(context, title: 'Sheet', builder: (_) => const Text('body')),
              ),
            ),
          ),
        ),
      ),
    );
    expect(glassLayers(tester), 1);
    await tester.tap(find.bySemanticsLabel('Alerts'));
    await tester.pumpAndSettle();
    expect(find.text('body'), findsOneWidget);
    expect(glassLayers(tester), 2);
  });
}
