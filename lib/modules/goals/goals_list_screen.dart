import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/goals/goal.dart';
import 'package:its_time/modules/goals/goal_edit_screen.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Design "GoalsList": the week card and today's goals with progress
/// rings. Reached from the drawer, so no tab is lit.
class GoalsListScreen extends ConsumerStatefulWidget {
  const GoalsListScreen({super.key});

  @override
  ConsumerState<GoalsListScreen> createState() => _GoalsListScreenState();
}

class _GoalsListScreenState extends ConsumerState<GoalsListScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openEditor([String? id]) async {
    final checkIns = ref.read(goalsProvider).checkIns;
    final deleted = await Navigator.of(context)
        .push<Goal>(appRoute(GoalEditScreen(goalId: id)));
    if (deleted == null || !mounted) return;
    final kept = [
      for (final c in checkIns)
        if (c.goalId == deleted.id) c,
    ];
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.goalDeleted),
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () =>
                ref.read(goalsProvider.notifier).restore(deleted, kept),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final state = ref.watch(goalsProvider);
    final active = state.active;
    final now = AppUtils.now();

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        extendBody: true,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.goals,
              subtitle: l10n.activeCount(active.length),
              onBack: () => Navigator.of(context).pop(),
              trailing: HeaderIconButton(
                icon: 'plus',
                label: l10n.addGoal,
                primary: true,
                onTap: _openEditor,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  96 + MediaQuery.paddingOf(context).bottom,
                ),
                child: active.isEmpty
                    ? _EmptyGoals(onAdd: _openEditor)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          WeekCard(
                            summary: weekSummary(active, state.checkIns, now),
                            now: now,
                          ),
                          SectionLabel(l10n.today),
                          for (final g in active)
                            GoalCard(
                              goal: g,
                              checkIns: state.checkIns,
                              now: now,
                              onTap: () => _openEditor(g.id),
                              onAddOne: () {
                                HapticFeedback.lightImpact();
                                ref
                                    .read(goalsProvider.notifier)
                                    .addOne(g.id, now);
                              },
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: const AppTabBar(active: null),
      ),
    );
  }
}

/// Brand gradient card: "This week", "18 of 25", "check-ins done", and 7
/// day bars (track 18x52 radius 6, white 18%; white fill from the bottom).
class WeekCard extends StatelessWidget {
  const WeekCard({super.key, required this.summary, required this.now});

  final ({int done, int planned, List<double> days}) summary;
  final DateTime now;

  static const _lightBlue = Color(0xFFDBEAFE);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final code = Localizations.localeOf(context).languageCode;
    final monday = weekStart(now);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2563EB), Color(0xFF3B82F6), Color(0xFF38BDF8)],
          stops: [0, .6, 1],
        ),
      ),
      child: Row(
        spacing: 16,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(l10n.thisWeek, style: ts(13, FontWeight.w400, _lightBlue)),
                Text(
                  l10n.doneOfPlanned(summary.done, summary.planned),
                  style: ts(28, FontWeight.w800, Colors.white, height: 1.1),
                ),
                // "best week yet" needs two weeks of history (open
                // question 1), so only "check-ins done" for now.
                Text(
                  l10n.checkInsDone,
                  style: ts(13, FontWeight.w400, _lightBlue),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 170,
            child: Row(
              spacing: 4,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      spacing: 4,
                      children: [
                        Container(
                          width: 18,
                          height: 52,
                          alignment: Alignment.bottomCenter,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: FractionallySizedBox(
                            heightFactor: summary.days[i].clamp(0.0, 1.0),
                            widthFactor: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          DateFormat('EEEEE', code).format(
                            DateTime(monday.year, monday.month, monday.day + i),
                          ),
                          style: ts(
                            11,
                            FontWeight.w700,
                            i == now.weekday - 1 ? Colors.white : _lightBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Goal card: colour tile 44, title 16/700, subtitle 12 muted, an action
/// line (streak, "+ 1 glass", or "2 more to hit this week") and the ring.
class GoalCard extends ConsumerWidget {
  const GoalCard({
    super.key,
    required this.goal,
    required this.checkIns,
    required this.now,
    required this.onTap,
    required this.onAddOne,
  });

  final Goal goal;
  final List<GoalCheckIn> checkIns;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onAddOne;

  String _subtitle(BuildContext context, WidgetRef ref, int done) {
    final l10n = context.l10n;
    final g = goal;
    if (g.kind == GoalKind.linkedAlarm) {
      final label = g.linkedAlarmId == null
          ? null
          : ref.watch(goalAlarmLabelProvider(g.linkedAlarmId!));
      return label == null
          ? l10n.everyDayLinkedAny
          : l10n.everyDayLinked(label);
    }
    switch (g.type) {
      case GoalType.weeklyTarget:
        return l10n.weeklyDone(g.target, done);
      case GoalType.oneTime:
        final code = Localizations.localeOf(context).languageCode;
        return l10n.onDate(LocaleFormats.shortDay(code, g.date ?? now));
      case GoalType.dailyHabit when g.counts:
        return l10n.todayCountOf(
          GoalLog(g, checkIns).valueOn(now),
          g.target,
          g.unit,
        );
      case GoalType.dailyHabit:
        final days = switch (g.weekdays) {
          final w when w.length == 7 => l10n.daysDaily,
          final w when w.length == 5 && !w.contains(6) && !w.contains(7) =>
            l10n.daysWeekdays,
          final w => l10n.daysPerWeek(w.length),
        };
        final at = g.remindOn(now);
        if (at == null) return days;
        return '$days · ${l10n.reminderAt(LocaleFormats.formatTime(context, at))}';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final (done, total) = goalProgress(goal, checkIns, now);
    final streak = goal.trackStreak ? goalStreak(goal, checkIns, now) : 0;

    Widget? action;
    if (goal.counts) {
      action = Padding(
        padding: const EdgeInsets.only(top: 2),
        child: _AddOnePill(
          label: l10n.addOne(goal.unitOne.isEmpty ? goal.unit : goal.unitOne),
          onTap: onAddOne,
        ),
      );
    } else if (goal.type == GoalType.weeklyTarget) {
      final left = goal.target - done;
      action = Text(
        left > 0 ? l10n.moreThisWeek(left) : l10n.weekTargetMet,
        style: ts(12, FontWeight.w700, t.tintText),
      );
    } else if (streak > 0) {
      action = Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          AppIcon('flame', size: 13, color: _streakOrange),
          Text(
            l10n.streakDays(streak),
            style: ts(12, FontWeight.w800, _streakOrange),
          ),
        ],
      );
    } else if (goal.type == GoalType.oneTime && done == total) {
      action = Text(l10n.completed, style: ts(12, FontWeight.w700, t.tintText));
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          spacing: 12,
          children: [
            GoalTile(icon: goal.icon, size: 44),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(goal.title, style: ts(16, FontWeight.w700, t.text)),
                  Text(
                    _subtitle(context, ref, done),
                    style: ts(12, FontWeight.w400, t.muted),
                  ),
                  ?action,
                ],
              ),
            ),
            ProgressRing(
              value: total == 0 ? 0 : done / total,
              color: goal.color,
              label: '$done/$total',
            ),
          ],
        ),
      ),
    );
  }
}

/// Streak text and flame.
const _streakOrange = Color(0xFFF97316);

/// Colour tile: the goal colour at 13% with the icon in the colour.
/// Radius is 32% of the size (44 → 14, 46 → 15).
class GoalTile extends StatelessWidget {
  const GoalTile({super.key, required this.icon, required this.size});

  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = GoalIcons.colorOf(icon);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.withAlpha(0x22),
        borderRadius: BorderRadius.circular((size * .32).roundToDouble()),
      ),
      child: AppIcon(icon, size: 22, color: c),
    );
  }
}

/// "+ 1 glass": height 28, padding 0 10, radius 14, tint, `plus` 13
/// stroke 2.6, 12/800 tintText.
class _AddOnePill extends StatelessWidget {
  const _AddOnePill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      child: Material(
        color: t.tint,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                AppIcon('plus', size: 13, color: t.tintText, strokeWidth: 2.6),
                Text(label, style: ts(12, FontWeight.w800, t.tintText)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ring 54x54, stroke 6, track surface2, round-capped arc from 12 o'clock,
/// label 13/800 in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.color,
    required this.label,
  });

  final double value;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SizedBox.square(
      dimension: 54,
      child: CustomPaint(
        painter: _RingPainter(
          value: value.clamp(0.0, 1.0),
          color: color,
          track: t.surface2,
        ),
        child: Center(
          child: Text(label, style: ts(13, FontWeight.w800, t.text)),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.color,
    required this.track,
  });

  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - stroke / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint
          ..color = color
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// `target` 64, "No goals yet", the hint and "Add goal".
class _EmptyGoals extends StatelessWidget {
  const _EmptyGoals({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: Column(
        children: [
          const IconTile(icon: 'target', size: 64, radius: 20),
          const SizedBox(height: 16),
          Text(
            l10n.noGoals,
            textAlign: TextAlign.center,
            style: ts(18, FontWeight.w700, t.text),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.noGoalsBody,
            textAlign: TextAlign.center,
            style: ts(14, FontWeight.w400, t.muted),
          ),
          const SizedBox(height: 20),
          AppButton.primary(
            label: l10n.addGoal,
            leadingIcon: 'plus',
            expand: false,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            onTap: onAdd,
          ),
        ],
      ),
    );
  }
}
