@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/alarm_ring/alarm_ring_view.dart';
import 'package:its_time/modules/language_settings/language_screen.dart';

import '../test_helpers.dart';
import '../location/sample_location.dart' show stillAnimations;
import 'golden_helpers.dart';

/// Languages row of the design: "Language" and the ring screen in Hindi,
/// German and Japanese (LangRingHi / LangRingDe / LangRingJa), light and
/// dark. Update with `flutter test --update-goldens --tags golden`.
void main() {
  final screens = <String, (Widget, String)>{
    'Language': (const LanguageScreen(phoneLanguageCode: 'en'), 'en'),
    for (final (name, code) in [('Hi', 'hi'), ('De', 'de'), ('Ja', 'ja')])
      'LangRing$name': (
        AlarmRingView(
          time: DateTime(2026, 12, 5, 6, 30),
          onSnooze: () {},
          onStop: () {},
        ),
        code,
      ),
  };

  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      final name = '${dark ? 'dark_' : ''}${e.key}';
      testWidgets(name, (tester) async {
        enableShadows();
        await setPhoneSize(tester);
        await pumpScreen(
          tester,
          stillAnimations(
            // The clock follows the phone: the German design is a 24 h
            // phone.
            e.key == 'LangRingDe' ? _phoneOn24h(e.value.$1) : e.value.$1,
          ),
          prefs: {'locale': e.value.$2},
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        );
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}

Widget _phoneOn24h(Widget child) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
    child: child,
  ),
);
