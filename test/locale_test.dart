import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:its_time/main.dart';
import 'package:its_time/services/locale_service.dart';
import 'package:its_time/services/profile_service.dart';

import 'test_helpers.dart';

void main() {
  group('AppLocales', () {
    test('phone default picks the first supported language', () {
      expect(
        AppLocales.phoneCode(const [Locale('it'), Locale('de', 'AT')]),
        'de',
      );
      expect(AppLocales.phoneCode(const [Locale('ko')]), 'en');
      expect(AppLocales.phoneCode(const []), 'en');
    });

    test('saved choice wins over the phone', () {
      expect(AppLocales.effective('ja', const [Locale('de')]), 'ja');
      expect(AppLocales.effective(null, const [Locale('hi', 'IN')]), 'hi');
      expect(AppLocales.effective('xx', const [Locale('fr')]), 'fr');
    });

    test('MaterialApp resolution follows the same rule and sets intl', () {
      final l = MyApp.resolveLocale(const [Locale('gu', 'IN')], const []);
      expect(l, const Locale('gu'));
      expect(Intl.defaultLocale, 'gu');
    });
  });

  group('ProfileController locale', () {
    Future<ProviderContainer> container(Map<String, Object> prefs) async {
      final p = await fakePrefs(prefs);
      final c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(p)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('setLocale saves, applies and updates intl', () async {
      final c = await container(const {});
      expect(c.read(profileProvider).localeCode, isNull);
      await c.read(profileProvider.notifier).setLocale('de');
      expect(c.read(profileProvider).locale, const Locale('de'));
      expect(Intl.defaultLocale, 'de');
      expect(c.read(sharedPreferencesProvider).getString('locale'), 'de');
    });

    test('followPhoneLanguage forgets the saved choice', () async {
      final c = await container(const {'locale': 'ru'});
      expect(c.read(profileProvider).localeCode, 'ru');
      await c.read(profileProvider.notifier).followPhoneLanguage();
      expect(c.read(profileProvider).localeCode, isNull);
      expect(c.read(sharedPreferencesProvider).getString('locale'), isNull);
    });

    test('saved language is applied to intl on start', () async {
      final c = await container(const {'locale': 'ja'});
      c.read(profileProvider);
      expect(Intl.defaultLocale, 'ja');
    });
  });
}
