import 'package:flutter/widgets.dart';
import 'package:its_time/l10n/app_localizations.dart';

class AppUtils {
  /// The app's clock. Tests fix it so goldens don't change with the time
  /// of day or the date.
  static DateTime Function() now = DateTime.now;

  /// 5:00–11:59 morning, 12:00–16:59 afternoon, otherwise evening.
  static String greeting(AppLocalizations l10n, [DateTime? now]) {
    final h = (now ?? AppUtils.now()).hour;
    if (h >= 5 && h < 12) return l10n.goodMorning;
    if (h >= 12 && h < 17) return l10n.goodAfternoon;
    return l10n.goodEvening;
  }

  static bool isMorning([DateTime? now]) {
    final h = (now ?? AppUtils.now()).hour;
    return h >= 5 && h < 12;
  }

  /// "Good evening, Aarav", or just the greeting without a name.
  static String greetingLine(AppLocalizations l10n, String name) {
    final g = greeting(l10n);
    return name.trim().isEmpty ? g : l10n.greetingWithName(g, name.trim());
  }
}

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
