// S-07 in the app: S27 switches the whole app at once (texts from GET /strings, English for any
// missing key), every request says the language, the profile is told, and the choice survives a restart.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/l10n/language.dart';
import 'package:vibra_app/core/router/router.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'account_test.dart' show tapSetting;

class FakeStrings {
  final profile = FakeProfile();
  final languages = <String?>[];
  final patches = <Map>[];
  final catalogLangs = <String?>[];
  var meReads = 0;

  FakeResponse call(RequestOptions o) {
    languages.add(o.headers['Accept-Language'] as String?);
    if (o.path.endsWith('/catalog/tags')) catalogLangs.add(o.queryParameters['lang']?.toString());
    if (o.path.endsWith('/me') && o.method == 'GET') meReads++;
    if (o.path.endsWith('/strings')) {
      final lang = o.queryParameters['lang'];
      return FakeResponse(200, {
        'language': lang,
        'version': 'v-$lang',
        'strings': lang == 'hi' ? {'language.title': 'भाषा', 'settings.title': 'सेटिंग्स'} : <String, String>{},
      });
    }
    if (o.path.endsWith('/me') && o.method == 'PATCH') {
      final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
      if (body.containsKey('language')) patches.add(body);
    }
    return profile.call(o);
  }
}

void main() {
  testWidgets('S27: Hindi switches at once, requests say hi, the profile is told, and it survives a restart', (tester) async {
    final server = FakeStrings();
    final db = memoryDb();
    final app = await pumpVibraApp(tester, db: db, server: server.call);
    await settle(tester);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'profile-settings');
    await tapSetting(tester, 'settings-language');
    expect(find.text('Language'), findsOneWidget);
    for (final name in ['English', 'हिन्दी', 'ગુજરાતી', 'Filipino', 'Español', 'Português', '日本語']) {
      expect(find.text(name), findsOneWidget);
    }

    final meBefore = server.meReads;
    await tapKey(tester, 'language-hi');
    // Drift read, download, cache write, rebuild: a few real async turns.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await settle(tester);
    expect(find.text('भाषा'), findsOneWidget); // this screen's title, from the server table
    expect(server.patches.single, {'language': 'hi'});
    expect(server.languages.last, 'hi');
    // Q-01: server-made labels follow the app language, not the phone's: the tag catalog is fetched in
    // Hindi and the profile (vibe label) is read again.
    expect(server.catalogLangs.last, 'hi');
    expect(server.meReads, greaterThan(meBefore));
    // A key the Hindi table lacks falls back to English.
    Navigator.of(tester.element(find.text('भाषा'))).pop();
    await settle(tester);
    expect(find.text('सेटिंग्स'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget); // not in the Hindi table: English

    await tester.pumpWidget(const SizedBox());
    await pumpVibraApp(tester, db: db, server: server.call);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
    expect(server.languages.last, 'hi');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  group('AN-05: the language set in the phone\'s settings', () {
    Future<void> turns(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
    }

    testWidgets('a new phone language (or the app\'s own in Settings) wins over the earlier pick', (tester) async {
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      final db = memoryDb();
      await db.writeSetting('app.language', 'hi');
      await db.writeSetting('app.language.device', 'en');
      tester.platformDispatcher.localeTestValue = const Locale('es');
      final app = await pumpVibraApp(tester, db: db, server: FakeStrings().call);
      await turns(tester);
      expect(app.container.read(appLanguageProvider).value, 'es');
      expect(await db.readSetting('app.language'), 'es');

      // Changed while the app runs.
      tester.platformDispatcher.localeTestValue = const Locale('ja');
      await turns(tester);
      expect(app.container.read(appLanguageProvider).value, 'ja');
      await settle(tester);
    });

    testWidgets('the same phone language, or one Vibra does not have, keeps the pick', (tester) async {
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      final db = memoryDb();
      await db.writeSetting('app.language', 'hi');
      await db.writeSetting('app.language.device', 'en');
      tester.platformDispatcher.localeTestValue = const Locale('fr');
      final app = await pumpVibraApp(tester, db: db, server: FakeStrings().call);
      await turns(tester);
      expect(app.container.read(appLanguageProvider).value, 'hi');
      await settle(tester);
    });
  });
}
