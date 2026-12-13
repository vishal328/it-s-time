import 'package:its_time/l10n/app_localizations.dart';

/// Languages on the picker, in design order.
class LanguageOption {
  const LanguageOption(this.code, this.nativeName, this.englishName);

  final String code;
  final String nativeName;

  /// Null on the English row.
  final String? englishName;

  String get badge => code.toUpperCase();

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return nativeName.toLowerCase().contains(q) ||
        (englishName ?? 'english').toLowerCase().contains(q) ||
        code.contains(q);
  }
}

const languageOptions = <LanguageOption>[
  LanguageOption('en', 'English', null),
  LanguageOption('es', 'Español', 'Spanish'),
  LanguageOption('pt', 'Português', 'Portuguese'),
  LanguageOption('fr', 'Français', 'French'),
  LanguageOption('hi', 'हिन्दी', 'Hindi'),
  LanguageOption('gu', 'ગુજરાતી', 'Gujarati'),
  LanguageOption('ja', '日本語', 'Japanese'),
  LanguageOption('de', 'Deutsch', 'German'),
  LanguageOption('ru', 'Русский', 'Russian'),
];

LanguageOption languageOptionFor(String code) => languageOptions.firstWhere(
  (o) => o.code == code,
  orElse: () => languageOptions.first,
);

/// [code]'s language name in the current UI language ("inglés" in es).
/// Unsupported codes come back upper-cased, as there is no name for them.
String localizedLanguageName(AppLocalizations l10n, String code) =>
    switch (code) {
      'en' => l10n.langNameEn,
      'es' => l10n.langNameEs,
      'pt' => l10n.langNamePt,
      'fr' => l10n.langNameFr,
      'hi' => l10n.langNameHi,
      'gu' => l10n.langNameGu,
      'ja' => l10n.langNameJa,
      'de' => l10n.langNameDe,
      'ru' => l10n.langNameRu,
      _ => code.toUpperCase(),
    };
