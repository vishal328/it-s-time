import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Words and numbers shared by the alarm screens.
abstract final class AlarmFormat {
  /// The alarm's name, or "Alarm".
  static String label(AppLocalizations l10n, AlarmItem a) =>
      a.label.trim().isEmpty ? l10n.alarm : a.label.trim();

  /// Today at the alarm's time, for formatting it.
  static DateTime timeOf(AlarmItem a, DateTime now) =>
      DateTime(now.year, now.month, now.day, a.hour, a.minute);

  static String toneName(AppLocalizations l10n, BuiltInTone t) =>
      switch (t.id) {
        'soft_bells' => l10n.toneSoftBells,
        'classic_beep' => l10n.toneClassicBeep,
        _ => l10n.toneMorningBreeze,
      };

  /// "Calm", "Gentle", "Loud".
  static String toneTag(AppLocalizations l10n, BuiltInTone t) => switch (t.id) {
    'soft_bells' => l10n.toneGentle,
    'classic_beep' => l10n.toneLoud,
    _ => l10n.toneCalm,
  };

  /// "Morning vibes" (a song, without its extension), "Soft bells", or
  /// "Default sound".
  static String soundName(AppLocalizations l10n, AlarmSound s) =>
      switch (s.kind) {
        AlarmSoundKind.system => l10n.defaultSound,
        AlarmSoundKind.tone => toneName(
          l10n,
          BuiltInTone.byId(s.toneId) ?? BuiltInTone.morningBreeze,
        ),
        AlarmSoundKind.file => songTitle(s.fileName ?? ''),
      };

  /// "Morning vibes.mp3" → "Morning vibes".
  static String songTitle(String fileName) {
    final dot = fileName.lastIndexOf('.');
    return dot > 0 ? fileName.substring(0, dot) : fileName;
  }

  /// Song length or position: "3:42", "0:45", "1:02:05".
  static String clock(int ms) {
    final d = Duration(milliseconds: ms < 0 ? 0 : ms);
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      final m = (d.inMinutes % 60).toString().padLeft(2, '0');
      return '${d.inHours}:$m:$s';
    }
    return '${d.inMinutes}:$s';
  }

  /// "Today", "Tomorrow" or the weekday ("Friday").
  static String day(BuildContext context, DateTime at, DateTime now) {
    final l10n = AppLocalizations.of(context);
    final days = DateTime(
      at.year,
      at.month,
      at.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    return switch (days) {
      0 => l10n.today,
      1 => l10n.tomorrow,
      _ => DateFormat(
        'EEEE',
        Localizations.localeOf(context).languageCode,
      ).format(at),
    };
  }

  /// A one-off alarm's line under its time: "Today only" or "Tomorrow".
  static String onceText(BuildContext context, AlarmItem a, DateTime now) {
    final l10n = AppLocalizations.of(context);
    final at = a.copyWith(enabled: true).nextRing(now);
    if (at == null) return l10n.todayOnly;
    final today = at.day == now.day && at.month == now.month;
    return today ? l10n.todayOnly : l10n.tomorrow;
  }

  /// A repeating alarm's days: "Every day", "Weekdays" or "Mon, Wed, Fri";
  /// '' for a one-off.
  static String repeatText(AppLocalizations l10n, String code, AlarmItem a) {
    if (!a.repeats) return '';
    if (a.days.length == 7) return l10n.everyDay;
    if (AlarmPreset.of(a.days) == AlarmPreset.weekdays) {
      return l10n.daysWeekdays;
    }
    return [
      for (final d in a.days.toList()..sort())
        DateFormat('EEE', code).format(DateTime(2024, 1, d)),
    ].join(', ');
  }

  /// "Wake up · Tomorrow, 6:30 AM".
  static String nextLine(
    BuildContext context,
    AlarmItem a,
    DateTime at,
    DateTime now,
  ) {
    final l10n = AppLocalizations.of(context);
    final when = l10n.dayTime(
      day(context, at, now),
      LocaleFormats.formatTime(context, at),
    );
    return '${label(l10n, a)} · $when';
  }

  /// "9 h 32 min", "32 min", "1 h".
  static String left(AppLocalizations l10n, DateTime now, DateTime at) =>
      LocaleFormats.duration(l10n, ringsInDuration(now, at));

  /// Narrow weekday letters, Monday first: M T W T F S S.
  static List<String> dayLetters(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return [
      for (var d = 1; d <= 7; d++)
        DateFormat('EEEEE', code).format(DateTime(2024, 1, d)),
    ];
  }

  /// Full weekday names, Monday first, for screen readers.
  static List<String> dayNames(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return [
      for (var d = 1; d <= 7; d++)
        DateFormat('EEEE', code).format(DateTime(2024, 1, d)),
    ];
  }
}
