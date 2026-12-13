@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/compass/compass_screen.dart';
import 'package:its_time/modules/compass/compass_sources.dart';

import '../compass/compass_fakes.dart';
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// "Compass" with a fake heading of 132° (South-east), light and dark.
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  for (final dark in [false, true]) {
    final name = '${dark ? 'dark_' : ''}Compass';
    testWidgets(name, (tester) async {
      enableShadows();
      final compass = fakeCompass();
      addTearDown(compass.close);
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const CompassScreen(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        overrides: [
          compassStreamProvider.overrideWithValue(compass.stream),
          compassLocationProvider.overrideWithValue(FakeLocation()),
        ],
      );
      compass.add(const CompassReading(heading: 132, accuracy: 10));
      await tester.pumpAndSettle();
      await settleAssets(tester);
      await expectGolden(tester, 'files/$name.png');
    });
  }
}
