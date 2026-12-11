import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/l10n/l10n.dart';
import 'package:vibra_app/core/l10n/strings_en.dart';
import 'package:vibra_app/core/l10n/time_ago.dart';

void main() {
  test('a full date names the month and keeps the year (never 12/9/2006)', () {
    final en = L10n(const Locale('en'), stringsEn);
    expect(fullDate(en, DateTime(2006, 12, 9)), 'Dec 9, 2006');
  });

  test('each language orders it its own way', () {
    final ja = L10n(const Locale('ja'), {...stringsEn, 'time.dateYear': '{year}年{month}{day}日', 'time.month.12': '12月'});
    expect(fullDate(ja, DateTime(2006, 12, 9)), '2006年12月9日');
  });
}
