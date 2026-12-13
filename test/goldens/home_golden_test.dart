@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';

import '../home/sample_home.dart';
import '../location/sample_location.dart' show stillAnimations;
import '../reminders/sample_reminders.dart' show useClock;
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// Design "New Home concepts" → "Concept: Bento board" (HomeBento), light
/// and dark, at 9:16 PM on Saturday 5 December with the sample data.
void main() {
  for (final dark in [false, true]) {
    final name = '${dark ? 'dark_' : ''}HomeBento';
    testWidgets(name, (tester) async {
      useClock(homeNow);
      enableShadows();
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        stillAnimations(const HomeScreen()),
        prefs: homePrefs(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        overrides: homeOverrides(),
      );
      await settleAssets(tester);
      await expectGolden(tester, 'files/$name.png');
    });
  }
}
