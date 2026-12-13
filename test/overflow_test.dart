import 'package:its_time/modules/location_alarms/location_arrived_screen.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/location_alarms/location_details_screen.dart';
import 'package:its_time/modules/location_alarms/location_draft.dart';
import 'package:its_time/modules/location_alarms/location_search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/modules/alarm_ring/alarm_ring_view.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_screen.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/language_settings/language_screen.dart';
import 'package:its_time/modules/language_setup/language_setup_screen.dart';
import 'package:its_time/modules/name_setup/name_setup_screen.dart';
import 'package:its_time/modules/onboarding/onboarding_screen.dart';
import 'package:its_time/modules/permissions_setup/permissions_setup_screen.dart';

import 'location/sample_location.dart';
import 'home/sample_home.dart';
import 'test_helpers.dart';

/// L6: the longest languages (German, Russian) and Hindi at 360 px wide with
/// text scale 1.3. No overflow, and no button label may be cut off or go
/// past 2 lines.
void main() {
  final screens = <String, Widget>{
    'LanguageSetup': const LanguageSetupScreen(),
    'Onboarding1': const OnboardingScreen(),
    'Onboarding2': const OnboardingScreen(initialPage: 1),
    'Onboarding3': const OnboardingScreen(initialPage: 2),
    'Name': const NameSetupScreen(),
    'Avatar': const AvatarSetupScreen(),
    'Permissions': const PermissionsSetupScreen(),
    'Home': const HomeScreen(),
    'Language': const LanguageScreen(phoneLanguageCode: 'en'),
    'Ring': AlarmRingView(
      time: DateTime(2026, 12, 5, 6, 30),
      onSnooze: () {},
      onStop: () {},
    ),
    'LocationList': stillAnimations(const LocationListScreen()),
    'LocationSearch': LocationSearchScreen(draft: LocationDraft()),
    'LocationDetails': LocationDetailsScreen(
      draft: LocationDraft()..setPlace(adajanStop),
    ),
    'LocationArrived': stillAnimations(
      LocationArrivedScreen(
        alarm: sampleLocationAlarms.first,
        at: DateTime(2026, 12, 5, 8, 12),
      ),
    ),
  };

  bool isButton(Widget w) =>
      w is AppButton ||
      w is TextLink ||
      const {'RingButton', '_SkipPill'}.contains(w.runtimeType.toString());

  for (final lang in ['de', 'ru', 'hi']) {
    for (final e in screens.entries) {
      testWidgets('$lang ${e.key} at 360 px, text x1.3', (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 2;
        tester.view.padding = const FakeViewPadding(top: 88);
        addTearDown(tester.view.reset);

        await pumpScreen(
          tester,
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: e.value,
            ),
          ),
          // Home's full sample data, so every tile is filled.
          prefs: homePrefs(locale: lang),
          overrides: homeOverrides(),
        );
        await tester.pump(const Duration(seconds: 1));

        final buttons = find.byWidgetPredicate(isButton);
        for (final b in buttons.evaluate()) {
          final paragraphs = find
              .descendant(
                of: find.byElementPredicate((el) => el == b),
                matching: find.byType(RichText),
              )
              .evaluate()
              .map((el) => el.renderObject! as RenderParagraph);
          for (final p in paragraphs) {
            final text = p.text.toPlainText();
            expect(
              p.didExceedMaxLines,
              isFalse,
              reason: '"$text" is cut off in ${b.widget.runtimeType}',
            );
            final lineHeight = p.getFullHeightForCaret(
              const TextPosition(offset: 0),
            );
            expect(
              p.size.height / lineHeight,
              lessThan(2.5),
              reason: '"$text" wraps past 2 lines',
            );
          }
        }
      });
    }
  }
}
