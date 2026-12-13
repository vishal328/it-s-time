import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/l10n/app_localizations.dart';

/// A time split into parts, so screens can size them differently
/// (ring screen: 88 px digits, 24 px "AM"/"Uhr", 28 px "午前" in front).
@immutable
class FormattedTime {
  const FormattedTime({
    required this.digits,
    this.period,
    this.periodFirst = false,
    this.suffix,
  });

  /// "6:30", "06:30".
  final String digits;

  /// "AM"/"PM", "午前"/"午後"; null on a 24 h clock.
  final String? period;

  /// Japanese puts the period before the digits.
  final bool periodFirst;

  /// After a 24 h time, e.g. "Uhr" in German; null when the language has none.
  final String? suffix;

  /// After the digits: the period on a 12 h clock, else the suffix.
  String? get trailing => periodFirst ? suffix : (period ?? suffix);

  /// One-line form: "6:30 AM", "午前6:30", "06:30 Uhr", "6:30".
  String get text {
    if (period != null && periodFirst) return '$period$digits';
    final t = trailing;
    return t == null ? digits : '$digits $t';
  }

  @override
  String toString() => text;
}

/// Dates, times and numbers per app language.
///
/// Clock: follows the phone's own setting only (Android "Use 24-hour
/// format", iOS "24-Hour Time"), whatever the app language: a 12 h phone
/// gets AM/PM, a 24 h phone gets 0–23. Japanese puts 午前/午後 in front.
class LocaleFormats {
  LocaleFormats._();

  static const _periodFirst = {'ja'};

  static bool use24h(BuildContext context) =>
      MediaQuery.alwaysUse24HourFormatOf(context);

  /// The phone's setting, for code without a `BuildContext`
  /// (notifications).
  static bool get phoneUses24h =>
      PlatformDispatcher.instance.alwaysUse24HourFormat;

  static FormattedTime time(BuildContext context, DateTime t) => timeFor(
    AppLocalizations.of(context),
    _code(context),
    t,
    use24h: use24h(context),
  );

  /// Also for code without a `BuildContext` (notifications).
  static FormattedTime timeFor(
    AppLocalizations l10n,
    String code,
    DateTime t, {
    required bool use24h,
  }) {
    if (use24h) {
      final s = l10n.clock24Suffix;
      return FormattedTime(
        digits: DateFormat.Hm(code).format(t),
        suffix: s.isEmpty ? null : s,
      );
    }
    return FormattedTime(
      digits: DateFormat('h:mm', code).format(t),
      period: t.hour < 12 ? l10n.timeAm : l10n.timePm,
      periodFirst: _periodFirst.contains(code),
    );
  }

  /// "6:30 AM", "午前6:30", "06:30 Uhr".
  static String formatTime(BuildContext context, DateTime t) =>
      time(context, t).text;

  /// Weekday with day and month: "Saturday, 5 December",
  /// "Samstag, 5. Dezember", "शनिवार, 5 दिसंबर", "12月5日 土曜日".
  static String longDate(String code, DateTime d) => switch (code) {
    'en' => DateFormat('EEEE, d MMMM', code),
    'ja' => DateFormat('MMMMd日 EEEE', code),
    _ => DateFormat.MMMMEEEEd(code),
  }.format(d);

  static String longDateOf(BuildContext context, DateTime d) =>
      longDate(_code(context), d);

  /// "Today", "Tomorrow", "Yesterday", else [longDate].
  static String relativeDay(
    AppLocalizations l10n,
    String code,
    DateTime d, {
    DateTime? now,
  }) {
    final n = now ?? AppUtils.now();
    final days = DateTime(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime(n.year, n.month, n.day)).inDays;
    return switch (days) {
      0 => l10n.today,
      1 => l10n.tomorrow,
      -1 => l10n.yesterday,
      _ => longDate(code, d),
    };
  }

  /// Note card date: "Today", "Yesterday", weekday and date within the last
  /// week ("Thu 3 Dec"), else "28 Nov", with the year when not this year
  /// ("28 Nov 2025").
  static String noteDate(
    AppLocalizations l10n,
    String code,
    DateTime d, {
    DateTime? now,
  }) {
    final n = now ?? AppUtils.now();
    final days = DateTime(
      n.year,
      n.month,
      n.day,
    ).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (days == 0) return l10n.today;
    if (days == 1) return l10n.yesterday;
    if (days > 1 && days < 7) {
      return switch (code) {
        'en' => DateFormat('EEE d MMM', code),
        _ => DateFormat.MMMEd(code),
      }.format(d);
    }
    if (d.year != n.year) {
      return switch (code) {
        'en' => DateFormat('d MMM y', code),
        _ => DateFormat.yMMMd(code),
      }.format(d);
    }
    return switch (code) {
      'en' => DateFormat('d MMM', code),
      _ => DateFormat.MMMd(code),
    }.format(d);
  }

  /// Editor meta: "Edited today, 9:12 AM", "Edited yesterday, …",
  /// "Edited 28 Nov, …".
  static String editedLine(BuildContext context, DateTime d, {DateTime? now}) {
    final l10n = AppLocalizations.of(context);
    final code = _code(context);
    final n = now ?? AppUtils.now();
    final time = formatTime(context, d);
    final days = DateTime(
      n.year,
      n.month,
      n.day,
    ).difference(DateTime(d.year, d.month, d.day)).inDays;
    return switch (days) {
      0 => l10n.editedToday(time),
      1 => l10n.editedYesterday(time),
      _ => l10n.editedOn(noteDate(l10n, code, d, now: n), time),
    };
  }

  /// Short weekday and date: "Sun 6 Dec", "dom, 6 dic", "12月6日(日)".
  static String shortDay(String code, DateTime d) => switch (code) {
    'en' => DateFormat('EEE d MMM', code),
    _ => DateFormat.MMMEd(code),
  }.format(d);

  /// Reminder meta line: just the time when [timeOnly] ("9:00 PM"), else
  /// "Today, 11:00 AM", "Yesterday, 8:00 AM" or "Sun 6 Dec, 10:00 AM".
  static String reminderWhen(
    BuildContext context,
    DateTime d, {
    bool timeOnly = false,
    DateTime? now,
  }) {
    final time = formatTime(context, d);
    if (timeOnly) return time;
    final l10n = AppLocalizations.of(context);
    final n = now ?? AppUtils.now();
    final days = DateTime(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime(n.year, n.month, n.day)).inDays;
    final day = switch (days) {
      0 => l10n.today,
      -1 => l10n.yesterday,
      _ => shortDay(_code(context), d),
    };
    return l10n.dayTime(day, time);
  }

  /// Timeline hour label: "2 PM", "午後2時", "14:00".
  static String hourLabel(BuildContext context, int hour) {
    final l10n = AppLocalizations.of(context);
    final code = _code(context);
    final t = DateTime(2000, 1, 1, hour % 24);
    if (use24h(context)) return DateFormat.Hm(code).format(t);
    final h = DateFormat('h', code).format(t);
    final period = hour % 24 < 12 ? l10n.timeAm : l10n.timePm;
    return _periodFirst.contains(code) ? '$period$h時' : '$h $period';
  }

  /// "4:00 to 5:30 PM": the shared AM/PM (or "Uhr") is said once.
  static String timeRange(BuildContext context, DateTime a, DateTime b) {
    final l10n = AppLocalizations.of(context);
    final start = time(context, a);
    final end = time(context, b);
    var s = start.text, e = end.text;
    if (start.periodFirst && start.period == end.period) {
      e = end.digits;
    } else if (!start.periodFirst &&
        start.trailing != null &&
        start.trailing == end.trailing) {
      s = start.digits;
    }
    return l10n.timeRange(s, e);
  }

  /// "30 min", "1 h", "1 h 30 min".
  static String duration(AppLocalizations l10n, Duration d) {
    final h = d.inHours, m = d.inMinutes % 60;
    if (h == 0) return l10n.durationMin(m);
    if (m == 0) return l10n.durationH(h);
    return l10n.durationHMin(h, m);
  }

  /// "Rings in 9 h 14 min" (rounded down to the minute).
  static String ringsIn(AppLocalizations l10n, Duration left) {
    final mins = left.isNegative ? 0 : left.inMinutes;
    return l10n.ringsIn(mins ~/ 60, mins % 60);
  }

  /// "20,000", "20.000", "20 000".
  static String number(String code, num n) =>
      NumberFormat.decimalPattern(code).format(n);

  /// Distance: "850 m" under 1 km (to 10 m), else "4.2 km" (one decimal
  /// under 10 km, whole km after). Radii use the same: "300 m", "1 km".
  static String distance(AppLocalizations l10n, String code, double metres) {
    if (metres < 1000) {
      final m = metres < 100 ? metres.round() : (metres / 10).round() * 10;
      if (m < 1000) return l10n.metres(number(code, m));
    }
    final km = metres / 1000;
    final f = NumberFormat.decimalPatternDigits(
      locale: code,
      decimalDigits: km < 10 && km != km.roundToDouble() ? 1 : 0,
    );
    return l10n.kilometres(f.format(km < 10 ? km : km.round()));
  }

  static String distanceOf(BuildContext context, double metres) =>
      distance(context.l10n, _code(context), metres);

  static String _code(BuildContext context) =>
      Localizations.localeOf(context).languageCode;
}
