// The app's own string table: no package. Every visible string is a key looked up with
// context.t('key'); {name} placeholders are filled from params. English for now; other languages add a
// map and an entry in _tables.
import 'package:flutter/widgets.dart';

import 'strings_en.dart';

class L10n {
  const L10n(this.locale, this._strings);

  final Locale locale;
  final Map<String, String> _strings;

  static const supported = ['en'];
  static const Map<String, Map<String, String>> _tables = {'en': stringsEn};

  /// The device language when supported, else English.
  factory L10n.forLocale(Locale device) {
    final code = supported.contains(device.languageCode) ? device.languageCode : 'en';
    return L10n(Locale(code), _tables[code]!);
  }

  /// The string for [key] with {placeholders} replaced; the key itself when missing (easy to spot).
  String t(String key, [Map<String, String> params = const {}]) {
    var value = _strings[key] ?? stringsEn[key] ?? key;
    params.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return value;
  }

  bool has(String key) => _strings.containsKey(key) || stringsEn.containsKey(key);
}

class L10nScope extends InheritedWidget {
  const L10nScope({super.key, required this.l10n, required super.child});

  final L10n l10n;

  static L10n of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<L10nScope>()?.l10n ?? L10n.forLocale(const Locale('en'));

  @override
  bool updateShouldNotify(L10nScope old) => old.l10n.locale != l10n.locale;
}

extension L10nX on BuildContext {
  String t(String key, [Map<String, String> params = const {}]) => L10nScope.of(this).t(key, params);
}
