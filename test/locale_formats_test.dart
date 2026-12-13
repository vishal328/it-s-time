import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/alarm_ring/alarm_ring_view.dart';
import 'package:its_time/utils/locale_formats.dart';

import 'test_helpers.dart';

void main() {
  final d = DateTime(2026, 12, 5, 6, 30);
  final evening = DateTime(2026, 12, 5, 18, 5);
  AppLocalizations l(String c) => lookupAppLocalizations(Locale(c));

  setUpAll(() async {
    for (final c in AppLocalizations.supportedLocales) {
      await initializeDateFormatting(c.languageCode);
    }
  });

  String time(String c, DateTime t, {required bool use24h}) =>
      LocaleFormats.timeFor(l(c), c, t, use24h: use24h).text;

  test('12-hour phone: AM/PM in every language', () {
    expect(time('en', d, use24h: false), '6:30 AM');
    expect(time('en', evening, use24h: false), '6:05 PM');
    expect(time('hi', d, use24h: false), '6:30 AM');
    expect(time('ja', d, use24h: false), '午前6:30');
    expect(time('ja', evening, use24h: false), '午後6:05');
    for (final c in ['de', 'es', 'pt', 'fr', 'ru']) {
      final text = time(c, evening, use24h: false);
      expect(text, startsWith('6:05'), reason: c);
      expect(text, isNot(contains('18')), reason: c);
    }
  });

  test('24-hour phone: 0-23 in every language', () {
    expect(time('en', evening, use24h: true), '18:05');
    expect(time('ja', d, use24h: true), '6:30');
    expect(time('de', d, use24h: true), '06:30 Uhr');
    expect(time('es', d, use24h: true), '6:30');
    expect(time('pt', d, use24h: true), '06:30');
    expect(time('fr', d, use24h: true), '06:30');
    expect(time('ru', evening, use24h: true), '18:05');
  });

  testWidgets('the clock follows the phone, not the language', (tester) async {
    late bool twelve, twentyFour;
    await pumpScreen(
      tester,
      Builder(
        builder: (context) {
          twelve = LocaleFormats.use24h(context);
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: Builder(
              builder: (context) {
                twentyFour = LocaleFormats.use24h(context);
                return const SizedBox();
              },
            ),
          );
        },
      ),
      // German defaults to 24 h, but the phone here is on 12 h.
      prefs: const {'locale': 'de'},
    );
    expect(twelve, isFalse);
    expect(twentyFour, isTrue);
  });

  test('Japanese period comes first, others trail', () {
    final ja = LocaleFormats.timeFor(l('ja'), 'ja', d, use24h: false);
    expect((ja.period, ja.periodFirst, ja.trailing), ('午前', true, null));
    final de = LocaleFormats.timeFor(l('de'), 'de', d, use24h: true);
    expect((de.digits, de.trailing), ('06:30', 'Uhr'));
  });

  test('long dates match the design', () {
    expect(LocaleFormats.longDate('en', d), 'Saturday, 5 December');
    expect(LocaleFormats.longDate('de', d), 'Samstag, 5. Dezember');
    expect(LocaleFormats.longDate('hi', d), 'शनिवार, 5 दिसंबर');
    expect(LocaleFormats.longDate('ja', d), '12月5日 土曜日');
  });

  test('relative days and rings-in come from ARB', () {
    final now = DateTime(2026, 12, 5, 21);
    String rel(String c, DateTime x) =>
        LocaleFormats.relativeDay(l(c), c, x, now: now);
    expect(rel('en', d), 'Today');
    expect(rel('en', DateTime(2026, 12, 6, 7)), 'Tomorrow');
    expect(rel('de', DateTime(2026, 12, 4)), 'Gestern');
    expect(rel('en', DateTime(2026, 12, 9)), 'Wednesday, 9 December');
    expect(
      LocaleFormats.ringsIn(l('en'), const Duration(hours: 9, minutes: 14)),
      'Rings in 9 h 14 min',
    );
    expect(
      LocaleFormats.ringsIn(l('ja'), const Duration(hours: 9, minutes: 14)),
      '9時間14分後に鳴ります',
    );
  });

  test('numbers per locale', () {
    expect(LocaleFormats.number('en', 20000), '20,000');
    expect(LocaleFormats.number('de', 20000), '20.000');
    expect(LocaleFormats.number('fr', 20000), '20 000');
  });

  testWidgets('ring view uses the app language and phone clock setting', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: AlarmRingView(time: d, onSnooze: () {}, onStop: () {}),
        ),
      ),
      prefs: const {'locale': 'de'},
    );
    expect(find.text('Samstag, 5. Dezember'), findsOneWidget);
    expect(find.text('06:30'), findsOneWidget);
    expect(find.text('Uhr'), findsOneWidget);
    expect(find.text('Aufstehen'), findsOneWidget);
    expect(find.text('5 Min. schlummern'), findsOneWidget);
    expect(find.text('Stopp'), findsOneWidget);
  });

  testWidgets('English phone set to 24 h shows 24 h on the ring view', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: AlarmRingView(time: evening, onSnooze: () {}, onStop: () {}),
        ),
      ),
    );
    expect(find.text('18:05'), findsOneWidget);
    expect(find.text('PM'), findsNothing);
  });
}
