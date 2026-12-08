// Settings > Appearance: System / Light / Dark switches the whole app at once, the Settings row shows
// the choice, and it survives a restart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'account_test.dart' show tapSetting;

ThemeMode appThemeMode(WidgetTester tester) => tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

void main() {
  testWidgets('Appearance: Dark applies at once, shows in Settings and survives a restart', (tester) async {
    final server = FakeProfile();
    final db = memoryDb();
    final app = await pumpVibraApp(tester, db: db, server: server.call);
    await settle(tester);
    expect(appThemeMode(tester), ThemeMode.system);

    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'profile-settings');
    await tapSetting(tester, 'settings-appearance');
    expect(find.text('Appearance'), findsOneWidget);
    for (final label in ['System default', 'Light', 'Dark']) {
      expect(find.text(label), findsOneWidget);
    }

    await tapKey(tester, 'appearance-dark');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(appThemeMode(tester), ThemeMode.dark);

    // Back on Settings, the row shows the choice.
    Navigator.of(tester.element(find.text('Appearance'))).pop();
    await settle(tester);
    expect(find.descendant(of: find.byKey(const Key('settings-appearance')), matching: find.text('Dark')), findsOneWidget);

    // Saved on the phone: a restart keeps it.
    await tester.pumpWidget(const SizedBox());
    await pumpVibraApp(tester, db: db, server: server.call);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
    expect(appThemeMode(tester), ThemeMode.dark);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
