@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';

import '../test_helpers.dart';
import 'golden_helpers.dart';

/// "QuickAdd": the sheet opened from the + over Home, light and dark.
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  for (final dark in [false, true]) {
    final name = '${dark ? 'dark_' : ''}QuickAdd';
    testWidgets(name, (tester) async {
      enableShadows();
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const HomeScreen(),
        prefs: const {'locale': 'en', 'user_name': 'Aarav'},
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      );
      await tester.tap(find.bySemanticsLabel('Quick add').last);
      await tester.pumpAndSettle();
      await settleAssets(tester);
      await expectGolden(tester, 'files/$name.png');
    });
  }
}
