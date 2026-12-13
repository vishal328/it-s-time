import 'dart:ui';

import 'package:intl/intl.dart';

/// The 9 app languages and how the effective one is picked.
///
/// The saved choice lives in `ProfileController` (prefs key `locale`;
/// `null` = follow the phone).
class AppLocales {
  AppLocales._();

  /// Design order.
  static const codes = ['en', 'es', 'pt', 'fr', 'hi', 'gu', 'ja', 'de', 'ru'];

  static const fallback = 'en';

  /// The phone's first language that the app supports, else English.
  static String phoneCode([List<Locale>? device]) {
    for (final l in device ?? PlatformDispatcher.instance.locales) {
      if (codes.contains(l.languageCode)) return l.languageCode;
    }
    return fallback;
  }

  /// The phone's own first language, supported or not (for the
  /// "Phone language: …" line).
  static String phoneLanguageRaw([List<Locale>? device]) {
    final list = device ?? PlatformDispatcher.instance.locales;
    return list.isEmpty ? fallback : list.first.languageCode;
  }

  /// Saved choice, else the phone default.
  static String effective(String? saved, [List<Locale>? device]) =>
      saved != null && codes.contains(saved) ? saved : phoneCode(device);

  /// Keeps `intl` (dates, numbers) in step with the UI language, also for
  /// code that runs without a `BuildContext`.
  static void applyIntl(String code) => Intl.defaultLocale = code;
}
