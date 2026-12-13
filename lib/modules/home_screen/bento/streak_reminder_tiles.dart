import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/modules/goals/goal.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/goals/goals_list_screen.dart';
import 'package:its_time/modules/home_screen/bento/bento_tile.dart';
import 'package:its_time/modules/home_screen/bento/next_alarm_tile.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

const _flame = Color(0xFFF97316);

/// The longest current streak among daily habits that track one, and that
/// goal's check-ins this week (Monday first).
({int days, List<bool> week}) homeStreak(GoalsState s, DateTime now) {
  Goal? best;
  var bestDays = 0;
  for (final g in s.goals) {
    if (!g.trackStreak) continue;
    final d = goalStreak(g, s.checkIns, now);
    if (best == null || d > bestDays) {
      best = g;
      bestDays = d;
    }
  }
  final monday = weekStart(now);
  final log = best == null ? null : GoalLog(best, s.checkIns);
  return (
    days: bestDays,
    week: [
      for (var i = 0; i < 7; i++)
        log?.doneOn(DateTime(monday.year, monday.month, monday.day + i)) ??
            false,
    ],
  );
}

/// The next reminder still to come and how many are left (not done, not
/// overdue).
({Reminder? next, DateTime? at, int left}) homeReminder(
  List<Reminder> all,
  DateTime now,
) {
  Reminder? next;
  DateTime? at;
  var left = 0;
  for (final r in all) {
    if (r.done || r.isOverdue(now)) continue;
    left++;
    final when = r.nextOccurrence(now);
    if (at == null || when.isBefore(at)) {
      next = r;
      at = when;
    }
  }
  return (next: next, at: at, left: left);
}

/// Streak (1 column, tap → Goals): `flame` + "Streak", "5 days", and the
/// week's days at the bottom (orange tick when done).
class StreakTile extends ConsumerStatefulWidget {
  const StreakTile({super.key});

  @override
  ConsumerState<StreakTile> createState() => _StreakTileState();
}

class _StreakTileState extends ConsumerState<StreakTile> with MinuteTick {
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final streak = homeStreak(ref.watch(goalsProvider), AppUtils.now());
    final letters = AlarmFormat.dayLetters(context);
    final days = l10n.streakDayCount(streak.days);
    return BentoTile(
      minHeight: bentoSmallHeight,
      onTap: () =>
          Navigator.of(context).push(appRoute<void>(const GoalsListScreen())),
      semanticLabel: '${l10n.streak}, $days',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon('flame', size: 22, color: _flame),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.streak,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(13, FontWeight.w700, t.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  days,
                  style: ts(30, FontWeight.w800, t.text, height: 1.1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: streak.week[i] ? _flame : t.surface2,
                      ),
                      child: streak.week[i]
                          ? const AppIcon(
                              'check',
                              size: 10,
                              strokeWidth: 3,
                              color: AppColors.white,
                            )
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(letters[i], style: ts(10, FontWeight.w700, t.faint)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Next reminder (1 column, tap → Reminders): bell tile and "{n} left",
/// title (2 lines max) and when. With none: "No reminders" → New
/// reminder.
class ReminderTile extends ConsumerStatefulWidget {
  const ReminderTile({super.key});

  @override
  ConsumerState<ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends ConsumerState<ReminderTile> with MinuteTick {
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final now = AppUtils.now();
    final data = homeReminder(ref.watch(remindersProvider), now);
    final next = data.next;

    final String title;
    final String subtitle;
    if (next == null) {
      title = l10n.noRemindersShort;
      subtitle = l10n.tapToAddOne;
    } else {
      final code = Localizations.localeOf(context).languageCode;
      title = next.title;
      subtitle = l10n.dayTime(
        LocaleFormats.relativeDay(l10n, code, data.at!, now: now),
        LocaleFormats.formatTime(context, data.at!),
      );
    }
    final left = data.left > 0 ? l10n.remindersLeft(data.left) : null;

    return BentoTile(
      minHeight: bentoSmallHeight,
      onTap: () => next == null
          ? AppNavigation.openReminderEditor(context)
          : AppNavigation.openReminders(context),
      semanticLabel: [title, subtitle, ?left].join(', '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconTile(icon: 'bell', size: 34, radius: 11, iconSize: 17),
              const Spacer(),
              if (left != null)
                Text(left, style: ts(12, FontWeight.w800, t.tintText)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ts(15, FontWeight.w800, t.text, height: 1.25),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ts(12, FontWeight.w400, t.muted),
          ),
        ],
      ),
    );
  }
}
