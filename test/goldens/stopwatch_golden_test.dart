@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/stopwatch/stopwatch_screen.dart';

import '../stopwatch/stopwatch_test.dart' show runningSample;
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// "Stopwatch" (zero) and "StopwatchRunning" (01:24.37 with three laps) on
/// the fixed test clock, light and dark.
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  for (final dark in [false, true]) {
    for (final running in [false, true]) {
      final name = '${dark ? 'dark_' : ''}Stopwatch${running ? 'Running' : ''}';
      testWidgets(name, (tester) async {
        enableShadows();
        await setPhoneSize(tester);
        await pumpScreen(
          tester,
          const StopwatchScreen(),
          prefs: {'locale': 'en', if (running) 'stopwatch': runningSample()},
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        );
        await settleAssets(tester, settle: !running);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}
