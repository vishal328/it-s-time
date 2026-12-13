import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/settings/edit_profile_screen.dart';
import 'package:its_time/modules/settings/settings_screen.dart';
import 'package:its_time/services/settings_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';

import '../settings/settings_test.dart' show FakeSettingsPlatform, profilePrefs;
import '../test_helpers.dart';
import 'golden_helpers.dart';

/// Designs "Settings", "SettingsNotifOff", "ProfileEdit" and
/// "ProfilePhoto", light and dark, at 390 x 844.
void main() {
  final screens = <String, (Widget, Map<String, Object>)>{
    'Settings': (const SettingsScreen(), profilePrefs),
    'SettingsNotifOff': (
      const SettingsScreen(),
      {...profilePrefs, AppPrefKeys.notifEnabled: false},
    ),
    'ProfileEdit': (const EditProfileScreen(), profilePrefs),
    'ProfilePhoto': (const EditProfileScreen(), profilePrefs),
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
          overrides: [
            settingsPlatformProvider.overrideWithValue(FakeSettingsPlatform()),
          ],
        );
        if (e.key == 'ProfilePhoto') {
          await tester.tap(find.bySemanticsLabel('Add a photo').first);
        }
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}
