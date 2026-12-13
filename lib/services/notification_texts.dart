import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/services/locale_service.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Notification and alarm texts in the saved app language.
///
/// These run outside a widget tree (scheduling, background isolates,
/// `Alarm.setWarningNotificationOnKill`), so the strings come from
/// `lookupAppLocalizations` instead of `context.l10n`.
class NotificationTexts {
  NotificationTexts(this.code) : l10n = lookupAppLocalizations(Locale(code));

  /// Reads the saved choice (or the phone default) straight from prefs, for
  /// code that has no `ProviderContainer`, such as a background isolate.
  factory NotificationTexts.fromPrefs(SharedPreferences prefs) =>
      NotificationTexts(
        AppLocales.effective(prefs.getString(AppPrefKeys.locale)),
      );

  final String code;
  final AppLocalizations l10n;

  /// Shown by the OS when the app is killed while alarms are set.
  String get killWarningTitle => l10n.killWarningTitle;
  String get killWarningBody => l10n.killWarningBody;

  /// Alarm notification: the alarm's name (default "Wake up") and
  /// "6:30 AM · Tap to stop or snooze".
  String alarmTitle(String? label) =>
      (label == null || label.trim().isEmpty) ? l10n.defaultAlarmLabel : label;

  String alarmBody(DateTime time, {bool? use24h}) {
    final t = LocaleFormats.timeFor(
      l10n,
      code,
      time,
      use24h: use24h ?? LocaleFormats.phoneUses24h,
    );
    return '${t.text} · ${l10n.alarmNotifBody}';
  }

  String get reminderTitle => l10n.reminderNotifTitle;

  /// The phone's clock style.
  bool get use24h => LocaleFormats.phoneUses24h;

  /// "4:00 PM" in the phone's clock style.
  String time(DateTime t) => LocaleFormats.timeFor(
    l10n,
    code,
    t,
    use24h: LocaleFormats.phoneUses24h,
  ).text;

  /// Reminder notification actions.
  String get markDone => l10n.markDone;
  String snoozeAction([int minutes = 10]) => l10n.snoozeFor(minutes);
  String get stop => l10n.stop;
}

/// Changes whenever the app language changes. The notification service
/// (not built yet) should `ref.listen` to this and re-schedule pending
/// reminder notifications, so their text is in the new language.
final notificationTextsProvider = Provider<NotificationTexts>((ref) {
  final saved = ref.watch(profileProvider.select((p) => p.localeCode));
  return NotificationTexts(AppLocales.effective(saved));
});
