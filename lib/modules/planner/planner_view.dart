import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:its_time/common/custom_pointer/dashed_rrect_painter.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/planner/agenda.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Header subtitle on the Planner tab: "Saturday · 4 of 6 done".
String plannerSubtitle(
  BuildContext context,
  List<AgendaItem> items,
  DateTime day,
) {
  final code = Localizations.localeOf(context).languageCode;
  return context.l10n.plannerSubtitle(
    DateFormat.EEEE(code).format(day),
    items.where((i) => i.done).length,
    items.length,
  );
}

/// Design "ReminderPlanner" body under the tabs: week strip, day
/// timeline and the Unscheduled tray.
class PlannerView extends ConsumerWidget {
  const PlannerView({
    super.key,
    required this.day,
    required this.onDay,
    required this.onOpen,
    required this.onOpenTask,
  });

  /// Selected day (date only).
  final DateTime day;
  final ValueChanged<DateTime> onDay;

  /// Tap on a block: open its task, reminder or alarm.
  final ValueChanged<AgendaItem> onOpen;

  /// Tap on an unscheduled pill.
  final ValueChanged<PlannerTask> onOpenTask;

  Future<void> _toggle(WidgetRef ref, AgendaItem item) async {
    HapticFeedback.selectionClick();
    switch (item.kind) {
      case AgendaKind.task:
        await ref.read(tasksProvider.notifier).toggleDone(item.id);
      case AgendaKind.reminder:
        await ref
            .read(remindersProvider.notifier)
            .toggleOccurrence(item.id, item.start);
      case AgendaKind.goal:
        await ref.read(goalsProvider.notifier).toggle(item.id, item.start);
      case AgendaKind.alarm:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(agendaProvider(day));
    final unscheduled = unscheduledTasks(ref.watch(tasksProvider));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        WeekStrip(day: day, onDay: onDay),
        if (items.isEmpty && !sameDay(day, AppUtils.now()))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              context.l10n.nothingPlanned,
              textAlign: TextAlign.center,
              style: ts(14, FontWeight.w400, context.tokens.muted),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: DayTimeline(
              day: day,
              items: items,
              onOpen: onOpen,
              onToggle: (i) => _toggle(ref, i),
            ),
          ),
        if (unscheduled.isNotEmpty)
          UnscheduledTray(tasks: unscheduled, onOpen: onOpenTask),
      ],
    );
  }
}

/// Monday to Sunday of the selected week, gap 4. Day: height 62, radius
/// 16, letter 11/700 muted, number 17/800, up to 3 dots 4x4 (gap 2).
/// Selected: primary with white text and dots.
///
/// Weeks are pages: the strip follows the finger and snaps to the next or
/// previous week, keeping the same weekday selected. A day picked
/// elsewhere slides the strip to its week.
class WeekStrip extends StatefulWidget {
  const WeekStrip({super.key, required this.day, required this.onDay});

  final DateTime day;
  final ValueChanged<DateTime> onDay;

  /// Page 0 is the week of 1 Jan 2001 (a Monday).
  static final _origin = DateTime.utc(2001);
  static const _pages = 200 * 52;

  static DateTime mondayOf(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));

  static int pageOf(DateTime d) {
    final m = mondayOf(d);
    final days = DateTime.utc(
      m.year,
      m.month,
      m.day,
    ).difference(_origin).inDays;
    return (days ~/ 7).clamp(0, _pages - 1);
  }

  static DateTime mondayOfPage(int page) {
    final u = _origin.add(Duration(days: page * 7));
    return DateTime(u.year, u.month, u.day);
  }

  @override
  State<WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<WeekStrip> {
  late final _controller = PageController(
    initialPage: WeekStrip.pageOf(widget.day),
  );

  /// Ignores the pages passed while sliding to a picked day.
  bool _moving = false;

  @override
  void didUpdateWidget(WeekStrip old) {
    super.didUpdateWidget(old);
    final target = WeekStrip.pageOf(widget.day);
    if (!_controller.hasClients) return;
    final current = _controller.page?.round() ?? target;
    if (current == target || _moving) return;
    if ((current - target).abs() > 1) {
      _controller.jumpToPage(target);
      return;
    }
    _moving = true;
    _controller
        .animateToPage(
          target,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() => _moving = false);
  }

  void _onPage(int page) {
    if (_moving || page == WeekStrip.pageOf(widget.day)) return;
    HapticFeedback.selectionClick();
    final monday = WeekStrip.mondayOfPage(page);
    widget.onDay(
      DateTime(monday.year, monday.month, monday.day + widget.day.weekday - 1),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 62,
    child: PageView.builder(
      controller: _controller,
      itemCount: WeekStrip._pages,
      onPageChanged: _onPage,
      itemBuilder: (context, page) => _Week(
        monday: WeekStrip.mondayOfPage(page),
        selected: widget.day,
        onDay: widget.onDay,
      ),
    ),
  );
}

class _Week extends ConsumerWidget {
  const _Week({
    required this.monday,
    required this.selected,
    required this.onDay,
  });

  final DateTime monday;
  final DateTime selected;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final code = Localizations.localeOf(context).languageCode;
    return Row(
      spacing: 4,
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final d = DateTime(monday.year, monday.month, monday.day + i);
                final on = sameDay(d, selected);
                final dots = ref.watch(agendaProvider(d)).length.clamp(0, 3);
                final fg = on ? t.onPrimary : t.text;
                return Semantics(
                  button: true,
                  selected: on,
                  label: DateFormat.MMMMEEEEd(code).format(d),
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onDay(d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 62,
                      decoration: BoxDecoration(
                        color: on ? t.primary : null,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 2,
                        children: [
                          Text(
                            DateFormat('EEEEE', code).format(d),
                            style: ts(
                              11,
                              FontWeight.w700,
                              on ? t.onPrimary : t.muted,
                              height: 1.36,
                            ),
                          ),
                          Text(
                            DateFormat.d(code).format(d),
                            style: ts(17, FontWeight.w800, fg, height: 1.36),
                          ),
                          SizedBox(
                            height: 4,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 2,
                              children: [
                                for (var k = 0; k < dots; k++)
                                  Container(
                                    width: 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: on ? t.onPrimary : t.primary,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Hour rows (46 px each), blocks and, on today, the red now line.
class DayTimeline extends StatefulWidget {
  const DayTimeline({
    super.key,
    required this.day,
    required this.items,
    required this.onOpen,
    required this.onToggle,
  });

  final DateTime day;
  final List<AgendaItem> items;
  final ValueChanged<AgendaItem> onOpen;
  final ValueChanged<AgendaItem> onToggle;

  @override
  State<DayTimeline> createState() => _DayTimelineState();
}

class _DayTimelineState extends State<DayTimeline> {
  final _nowKey = GlobalKey();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleTick();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void didUpdateWidget(DayTimeline old) {
    super.didUpdateWidget(old);
    if (!sameDay(old.day, widget.day)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Redraw on each new minute so the now line moves.
  void _scheduleTick() {
    final now = AppUtils.now();
    final toNextMinute = Duration(
      seconds: 60 - now.second,
      milliseconds: -now.millisecond,
    );
    _timer = Timer(toNextMinute, () {
      if (!mounted) return;
      setState(() {});
      _scheduleTick();
    });
  }

  /// Scroll so the now line (or the first block) is on screen.
  void _reveal() {
    if (!mounted) return;
    final target = _nowKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = AppUtils.now();
    final isToday = sameDay(widget.day, now);
    final items = widget.items;
    final (first, last) = Timeline.range(items, now: isToday ? now : null);
    final columns = overlapColumns(items);
    final firstItemTop = items.isEmpty
        ? null
        : Timeline.blockTop(items.first.start, first);

    return SizedBox(
      height: Timeline.height(first, last),
      child: LayoutBuilder(
        builder: (context, box) {
          final blocksWidth = box.maxWidth - Timeline.blockLeft;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (var h = first; h <= last; h++)
                Positioned(
                  left: 0,
                  right: 0,
                  top: (h - first) * Timeline.hourHeight,
                  child: _HourRow(label: LocaleFormats.hourLabel(context, h)),
                ),
              for (var i = 0; i < items.length; i++)
                Positioned(
                  left:
                      Timeline.blockLeft +
                      blocksWidth / columns[i].columns * columns[i].column,
                  width:
                      blocksWidth / columns[i].columns -
                      (columns[i].columns > 1 ? 2 : 0),
                  top: Timeline.blockTop(items[i].start, first),
                  height: Timeline.blockHeight(
                    items[i].end.difference(items[i].start),
                  ),
                  child: AgendaBlock(
                    item: items[i],
                    onTap: () => widget.onOpen(items[i]),
                    onToggle: items[i].toggleable
                        ? () => widget.onToggle(items[i])
                        : null,
                  ),
                ),
              if (isToday)
                Positioned(
                  key: _nowKey,
                  left: Timeline.nowLeft,
                  right: 0,
                  top: Timeline.offsetOf(now, first),
                  height: 2,
                  child: const _NowLine(),
                )
              else if (firstItemTop != null)
                Positioned(
                  key: _nowKey,
                  left: 0,
                  top: firstItemTop,
                  child: const SizedBox(width: 1, height: 40),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// "2 PM" (46 wide, right-aligned, 11/700 faint), gap 8, 1px line.
class _HourRow extends StatelessWidget {
  const _HourRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        SizedBox(
          width: Timeline.labelWidth,
          child: Text(
            label,
            textAlign: TextAlign.right,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: ts(11, FontWeight.w700, t.faint, height: 1.36),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 1, color: t.border)),
      ],
    );
  }
}

/// 2 px red line with a 10 px dot at its left end.
class _NowLine extends StatelessWidget {
  const _NowLine();

  static const color = Color(0xFFDC2626);

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: Container(color: color)),
        Positioned(
          left: -5,
          top: -4,
          child: Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}

/// Block: radius 12, the colour at 12% with a 4 px left edge, a 20 px tick
/// box, title 14/700 and meta 11 muted with the tag pill. Under 44 px tall
/// everything sits on one centred line.
class AgendaBlock extends StatelessWidget {
  const AgendaBlock({
    super.key,
    required this.item,
    required this.onTap,
    this.onToggle,
  });

  final AgendaItem item;
  final VoidCallback onTap;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < Timeline.compactBelow;
        final c = item.color;
        var meta = item.showRange
            ? LocaleFormats.timeRange(context, item.start, item.end)
            : LocaleFormats.formatTime(context, item.start);
        if (item.stepsTotal > 0) {
          meta =
              '$meta · ${l10n.stepsProgress(item.stepsDone, item.stepsTotal)}';
        }
        final tag = switch (item.tag) {
          AgendaTag.high => l10n.tagHigh,
          AgendaTag.alarm => l10n.alarm,
          AgendaTag.goal => l10n.tagGoal,
          null => null,
        };

        final title = Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ts(14, FontWeight.w700, item.done ? t.muted : t.text).copyWith(
            decoration: item.done ? TextDecoration.lineThrough : null,
            decorationColor: t.muted,
          ),
        );
        final metaRow = Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Text(
              meta,
              maxLines: 1,
              softWrap: false,
              style: ts(11, FontWeight.w400, t.muted, height: 1.36),
            ),
            if (tag != null) _TagPill(label: tag, color: c),
          ],
        );
        final check = _BlockCheck(
          done: item.done,
          color: c,
          onTap: onToggle,
          label: item.done ? l10n.markNotDone : l10n.markDone,
        );

        final content = compact
            ? Row(
                children: [
                  check,
                  const SizedBox(width: 8),
                  Flexible(child: title),
                  const SizedBox(width: 6),
                  Flexible(flex: 0, child: ClipRect(child: metaRow)),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  check,
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        title,
                        ClipRect(child: metaRow),
                      ],
                    ),
                  ),
                ],
              );

        return Semantics(
          button: true,
          label: '${item.title}, $meta${tag == null ? '' : ', $tag'}',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(
                color: c.withAlpha(0x1F),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: c),
                    Expanded(
                      child: Padding(
                        padding: compact
                            ? const EdgeInsets.symmetric(horizontal: 10)
                            : const EdgeInsets.fromLTRB(10, 6, 10, 6),
                        child: compact ? Center(child: content) : content,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BlockCheck extends StatelessWidget {
  const _BlockCheck({
    required this.done,
    required this.color,
    required this.onTap,
    required this.label,
  });

  final bool done;
  final Color color;
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? color : null,
        borderRadius: BorderRadius.circular(7),
        border: done ? null : Border.all(color: color, width: 2),
      ),
      child: done
          ? AppIcon('check', size: 12, color: Colors.white, strokeWidth: 3)
          : null,
    );
    if (onTap == null) return box;
    return Semantics(
      button: true,
      checked: done,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: box,
      ),
    );
  }
}

/// Height 18, padding 0 6, radius 6, colour bg, 10/800 white.
class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: 18,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: ts(10, FontWeight.w800, Colors.white, height: 1.2),
    ),
  );
}

/// "Unscheduled · 2", then dashed pills (height 32, radius 16, `list` 15
/// muted + title 13/700). Scrolls sideways.
class UnscheduledTray extends StatelessWidget {
  const UnscheduledTray({super.key, required this.tasks, required this.onOpen});

  final List<PlannerTask> tasks;
  final ValueChanged<PlannerTask> onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        spacing: 8,
        children: [
          Text(
            context.l10n.unscheduledCount(tasks.length),
            style: ts(12, FontWeight.w800, t.muted),
          ),
          for (final task in tasks)
            Semantics(
              button: true,
              child: GestureDetector(
                onTap: () => onOpen(task),
                child: CustomPaint(
                  painter: DashedRRectPainter(
                    color: t.border,
                    radius: 16,
                    dash: 4.5,
                    gap: 3,
                  ),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        AppIcon('list', size: 15, color: t.muted),
                        Text(
                          task.title,
                          style: ts(13, FontWeight.w700, t.text),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
