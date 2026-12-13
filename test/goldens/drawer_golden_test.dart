@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/drawer_data.dart';

import '../drawer_test.dart' show sampleCounts, sampleProfile;
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// "Drawer options", option F (DrawerF / dark_DrawerF): open over Home with
/// the sample data (Aarav, owl, counts 3 / 1 / 4 / 4 / 6).
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  for (final dark in [false, true]) {
    final name = '${dark ? 'dark_' : ''}DrawerF';
    testWidgets(name, (tester) async {
      enableShadows();
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const HomeScreen(),
        prefs: sampleProfile,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        overrides: [drawerCountsProvider.overrideWithValue(sampleCounts)],
      );
      await tester.tap(find.bySemanticsLabel('Menu').first);
      await tester.pumpAndSettle();
      await settleAssets(tester);
      await expectGolden(tester, 'files/$name.png');
    });
  }
}
