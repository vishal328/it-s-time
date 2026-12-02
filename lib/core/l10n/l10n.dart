// The app's own string table: no package. Every visible string is a key looked up with
// context.t('key'); {name} placeholders are filled from params. English is bundled (stringsEn); the other
// six languages come from the server (S-07, core/l10n/language.dart) and fall back to English per key.
import 'package:flutter/widgets.dart';

import 'strings_en.dart';

class L10n {
  const L10n(this.locale, this._strings);

  final Locale locale;
  final Map<String, String> _strings;

  static const supported = ['en', 'hi', 'gu', 'fil', 'es', 'pt', 'ja'];

  /// English only (bundled): tests and the first frame before the chosen language loads.
  factory L10n.forLocale(Locale device) => L10n(const Locale('en'), stringsEn);

  /// [lang] with the server's table [server] (English: server edits over the bundled table).
  factory L10n.of(String lang, Map<String, String> server) =>
      L10n(Locale(lang), lang == 'en' ? {...stringsEn, ...server} : server);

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
  // A new language, or its server table arriving (same locale, new texts).
  bool updateShouldNotify(L10nScope old) => old.l10n.locale != l10n.locale || !identical(old.l10n._strings, l10n._strings);
}

extension L10nX on BuildContext {
  String t(String key, [Map<String, String> params = const {}]) => L10nScope.of(this).t(key, params);
}
