import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/language_settings/language_screen.dart';
import 'package:its_time/services/profile_service.dart';

import 'test_helpers.dart';

/// A page that opens the Language screen, so Save and Back have somewhere
/// to return to.
class _Host extends StatelessWidget {
  const _Host();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => AppNavigation.openLanguage(context),
        child: const Text('open'),
      ),
    ),
  );
}

void main() {
  Future<ProviderContainer> open(WidgetTester tester) async {
    await setPhoneSize(tester);
    final c = await pumpScreen(tester, const _Host());
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsOneWidget);
    return c;
  }

  testWidgets('header shows the title and the phone language', (tester) async {
    await open(tester);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Phone language: English'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('tapping a row only selects; Save applies and goes back', (
    tester,
  ) async {
    final c = await open(tester);
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();
    // Still English: nothing applied yet.
    expect(find.text('Language'), findsOneWidget);
    expect(c.read(profileProvider).localeCode, 'en');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsNothing);
    expect(c.read(profileProvider).localeCode, 'de');
    expect(c.read(sharedPreferencesProvider).getString('locale'), 'de');
  });

  testWidgets('Back without saving keeps the old language', (tester) async {
    final c = await open(tester);
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsNothing);
    expect(c.read(profileProvider).localeCode, 'en');
  });

  testWidgets('search matches native or English name; no match message', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'RUSS');
    await tester.pump();
    expect(find.text('Русский'), findsOneWidget);
    expect(find.text('English'), findsNothing);

    await tester.enterText(find.byType(TextField), 'spanish');
    await tester.pump();
    expect(find.text('Español'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('No languages found'), findsOneWidget);
  });

  testWidgets('saved language shows its own texts', (tester) async {
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      const LanguageScreen(phoneLanguageCode: 'en'),
      prefs: const {'locale': 'de'},
    );
    expect(find.text('Sprache'), findsOneWidget);
    expect(find.text('Telefonsprache: Englisch'), findsOneWidget);
    expect(find.text('Speichern'), findsOneWidget);
  });

  testWidgets('drawer pill shows the native name and opens Language', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      const HomeScreen(),
      prefs: const {'locale': 'hi', 'user_name': 'Aarav'},
    );
    await tester.tap(find.bySemanticsLabel('मेनू').first);
    await tester.pumpAndSettle();
    expect(find.text('हिन्दी'), findsOneWidget);
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsOneWidget);
  });
}
