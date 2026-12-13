@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_screen.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/photo_sheet.dart';
import 'package:its_time/modules/language_setup/language_setup_screen.dart';
import 'package:its_time/modules/name_setup/name_setup_screen.dart';
import 'package:its_time/modules/onboarding/onboarding_screen.dart';
import 'package:its_time/modules/permissions_setup/permissions_setup_screen.dart';
import 'package:its_time/modules/splash_screen/splash_screen_view.dart';

import '../test_helpers.dart';
import 'golden_helpers.dart';

/// Screens at 390x844 @2x, light and dark. Compare by eye with
/// reqirements/launch_assets/reference/*.png once, then keep as
/// regression tests: `flutter test --update-goldens --tags golden`.
void main() {
  const named = {'locale': 'en', 'user_name': 'Aarav'};
  const owl = {
    'locale': 'en',
    'user_name': 'Aarav',
    'avatar_kind': 'buddy',
    'avatar_buddy': 'owl',
  };

  final screens = <String, (Widget, Map<String, Object>)>{
    'SplashBrand': (const SplashScreenView(), const {'locale': 'en'}),
    'LanguageSetup': (const LanguageSetupScreen(), const {'locale': 'en'}),
    'Onboarding1': (const OnboardingScreen(), const {'locale': 'en'}),
    'Onboarding2': (
      const OnboardingScreen(initialPage: 1),
      const {'locale': 'en'},
    ),
    'Onboarding3': (
      const OnboardingScreen(initialPage: 2),
      const {'locale': 'en'},
    ),
    'NameEmpty': (const NameSetupScreen(), const {'locale': 'en'}),
    'NameFilled': (const NameSetupScreen(), named),
    'AvatarEmpty': (const AvatarSetupScreen(), named),
    'AvatarPicked': (const AvatarSetupScreen(), owl),
    'Permissions': (const PermissionsSetupScreen(), const {'locale': 'en'}),
  };

  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      final name = '${dark ? 'dark_' : ''}${e.key}';
      testWidgets(name, (tester) async {
        enableShadows();
        await setPhoneSize(tester);
        await pumpScreen(
          tester,
          e.value.$1,
          prefs: e.value.$2,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        );
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
        // Let the splash timer finish so the test ends cleanly.
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
      });
    }

    testWidgets('${dark ? 'dark_' : ''}AvatarPhoto', (tester) async {
      enableShadows();
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        const AvatarSetupScreen(),
        prefs: owl,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      );
      final ctx = tester.element(find.byType(AvatarSetupScreen));
      showPhotoSheet(ctx);
      await tester.pumpAndSettle();
      await settleAssets(tester);
      await expectGolden(tester, 'files/${dark ? 'dark_' : ''}AvatarPhoto.png');
    });
  }
}
