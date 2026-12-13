import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/l10n/app_localizations_en.dart';
import 'package:its_time/main.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/language_setup/language_setup_screen.dart';
import 'package:its_time/modules/name_setup/name_setup_screen.dart';
import 'package:its_time/modules/onboarding/onboarding_screen.dart';
import 'package:its_time/modules/permissions_setup/permissions_setup_screen.dart';
import 'package:its_time/modules/splash_screen/splash_screen_view.dart';
import 'package:its_time/services/profile_service.dart';

import 'test_helpers.dart';

void main() {
  group('greeting', () {
    final l = AppLocalizationsEn();
    test('morning 5:00–11:59', () {
      expect(AppUtils.greeting(l, DateTime(2026, 1, 1, 5)), 'Good morning');
      expect(
        AppUtils.greeting(l, DateTime(2026, 1, 1, 11, 59)),
        'Good morning',
      );
    });
    test('afternoon 12:00–16:59', () {
      expect(AppUtils.greeting(l, DateTime(2026, 1, 1, 12)), 'Good afternoon');
      expect(
        AppUtils.greeting(l, DateTime(2026, 1, 1, 16, 59)),
        'Good afternoon',
      );
    });
    test('evening otherwise', () {
      expect(AppUtils.greeting(l, DateTime(2026, 1, 1, 17)), 'Good evening');
      expect(AppUtils.greeting(l, DateTime(2026, 1, 1, 4, 59)), 'Good evening');
    });
  });

  testWidgets('startup: first run shows the brand splash', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(tester, const StartupGate(), prefs: {});
    expect(find.byType(SplashScreenView), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageSetupScreen), findsOneWidget);
  });

  testWidgets('startup: second launch opens Home', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      const StartupGate(),
      prefs: {'first_run_done': true, 'locale': 'en'},
    );
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('language change switches strings immediately', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(tester, const LanguageSetupScreen());
    expect(find.text('Choose your language'), findsOneWidget);
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    expect(find.text('Elige tu idioma'), findsOneWidget);
  });

  testWidgets('language search filters by English name', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(tester, const LanguageSetupScreen());
    await tester.enterText(find.byType(TextField), 'japan');
    await tester.pump();
    expect(find.text('日本語'), findsOneWidget);
    expect(find.text('Español'), findsNothing);
  });

  testWidgets('onboarding Skip goes to Name', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(tester, const OnboardingScreen());
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(NameSetupScreen), findsOneWidget);
  });

  testWidgets('Name: Continue disabled while empty, enabled when filled', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final c = await pumpScreen(tester, const NameSetupScreen());
    AppButton button() => tester.widget<AppButton>(find.byType(AppButton));
    expect(button().onTap, isNull);

    await tester.enterText(find.byType(TextField), '  Aarav ');
    await tester.pump();
    expect(button().onTap, isNotNull);
    expect(find.text('8/24'), findsOneWidget);

    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    expect(c.read(profileProvider).userName, 'Aarav');
  });

  testWidgets('Name Skip goes to Permissions', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(tester, const NameSetupScreen());
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(PermissionsSetupScreen), findsOneWidget);
  });

  testWidgets('Name: no Back button or step bars; phone back goes to '
      'onboarding', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(tester, const NameSetupScreen());
    expect(find.byType(SquareBackButton), findsNothing);
    expect(find.byType(StepBars), findsNothing);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('first_run_done is set only when Permissions is left', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final c = await pumpScreen(tester, const PermissionsSetupScreen());
    expect(c.read(profileProvider).firstRunDone, isFalse);
    await tester.tap(find.text("I'll do this later"));
    await tester.pumpAndSettle();
    expect(c.read(profileProvider).firstRunDone, isTrue);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Continue asks for what is not allowed yet, then goes Home', (
    tester,
  ) async {
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    final asked = <int>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      switch (call.method) {
        case 'checkPermissionStatus':
          return 0; // denied, still askable
        case 'requestPermissions':
          final list = (call.arguments as List).cast<int>();
          asked.addAll(list);
          return {for (final p in list) p: 1}; // granted
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await setPhoneSize(tester);
    final c = await pumpScreen(tester, const PermissionsSetupScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(asked, [
      Permission.notification.value,
      Permission.locationWhenInUse.value,
    ]);
    expect(c.read(profileProvider).firstRunDone, isTrue);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('profile survives a restart', (tester) async {
    final prefs = await fakePrefs();
    final c1 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    await c1.read(profileProvider.notifier).setUserName('Aarav');
    await c1.read(profileProvider.notifier).selectBuddy('owl');
    c1.dispose();
    final c2 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c2.dispose);
    final p = c2.read(profileProvider);
    expect(p.userName, 'Aarav');
    expect(p.avatarKind, AvatarKind.buddy);
    expect(p.avatarBuddy, 'owl');
  });
}
