import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/l10n/app_localizations.dart';

void main() {
  AppLocalizations l(String code) => lookupAppLocalizations(Locale(code));

  test('all 9 languages are supported', () {
    expect(
      AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet(),
      {'en', 'es', 'pt', 'fr', 'hi', 'gu', 'ja', 'de', 'ru'},
    );
  });

  test('app name is never translated', () {
    for (final loc in AppLocalizations.supportedLocales) {
      expect(lookupAppLocalizations(loc).appName, "It's Time");
    }
  });

  test('Russian plurals use one/few/many', () {
    final ru = l('ru');
    expect(ru.notesCount(1), '1 заметка');
    expect(ru.notesCount(3), '3 заметки');
    expect(ru.notesCount(5), '5 заметок');
    expect(ru.notesCount(21), '21 заметка');
  });

  test('English plurals and placeholders', () {
    final en = l('en');
    expect(en.notesCount(1), '1 note');
    expect(en.notesCount(4), '4 notes');
    expect(en.ringsIn(9, 14), 'Rings in 9 h 14 min');
    expect(en.phoneLanguage(en.langNameEn), 'Phone language: English');
  });

  test('design starter strings', () {
    expect(l('de').ringsIn(9, 14), 'Klingelt in 9 Std. 14 Min.');
    expect(l('ja').snoozeFor(5), 'スヌーズ 5分');
    expect(l('hi').snoozeFor(5), '5 मिनट स्नूज़');
    expect(l('de').snoozeFor(5), '5 Min. schlummern');
    expect(l('hi').stop, 'बंद करें');
  });
}
