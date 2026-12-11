// "6 hours ago", "1 day ago", "Nov 13" (the prototype's visitor and notification times).
import 'package:flutter/material.dart';

import 'l10n.dart';

/// A clock time in the phone's own style: "12:56 AM" with 12-hour time on, "00:56" with 24-hour.
String clockTime(BuildContext context, DateTime t) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(t.toLocal()), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));

String timeAgo(L10n l, DateTime then, DateTime now) {
  final d = now.difference(then);
  if (d.inMinutes < 1) return l.t('time.justNow');
  if (d.inMinutes < 60) return l.t('time.minutesAgo', {'n': '${d.inMinutes}'});
  if (d.inHours < 24) return d.inHours == 1 ? l.t('time.hourAgo') : l.t('time.hoursAgo', {'n': '${d.inHours}'});
  if (d.inDays < 7) return d.inDays == 1 ? l.t('time.dayAgo') : l.t('time.daysAgo', {'n': '${d.inDays}'});
  final local = then.toLocal();
  return l.t('time.date', {'month': l.t('time.month.${local.month}'), 'day': '${local.day}'});
}

/// The time on a chat row (S11): "14:05" today, "Yesterday", a weekday within the week, else the date.
/// [clock] formats today's time (pass [clockTime] to follow the phone's 12/24-hour setting).
String chatTime(L10n l, DateTime then, DateTime now, {String Function(DateTime)? clock}) {
  final t = then.toLocal(), n = now.toLocal();
  final day = DateTime(t.year, t.month, t.day), today = DateTime(n.year, n.month, n.day);
  final days = today.difference(day).inDays;
  if (days <= 0) return clock?.call(t) ?? '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
  if (days == 1) return l.t('time.yesterday');
  if (days < 7) return l.t('time.weekday.${t.weekday}');
  return l.t('time.date', {'month': l.t('time.month.${t.month}'), 'day': '${t.day}'});
}

/// A full date with the year, in the reader's language and order ("Dec 9, 2006", "9 Dec 2006",
/// "2006年12月9日"): never the ambiguous 12/9/2006.
String fullDate(L10n l, DateTime d) =>
    l.t('time.dateYear', {'month': l.t('time.month.${d.month}'), 'day': '${d.day}', 'year': '${d.year}'});
