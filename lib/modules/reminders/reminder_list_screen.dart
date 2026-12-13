import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/planner/agenda.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/planner_view.dart';
import 'package:its_time/modules/planner/task_edit_screen.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_edit_screen.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

enum _View { upcoming, done }

/// Design "ReminderList": Reminders/Planner tabs, Upcoming/Done, and
/// reminders grouped into Overdue, Today, Tomorrow and Later.
class ReminderListScreen extends ConsumerStatefulWidget {
  const ReminderListScreen({super.key, this.initialTab = PlannerTab.reminders});

  /// Opened on the Planner from a task notification.
  final PlannerTab initialTab;

  @override
  ConsumerState<ReminderListScreen> createState() => _ReminderListScreenState();
}

class _ReminderListScreenState extends ConsumerState<ReminderListScreen> {
  final _scroll = ScrollController();
  _View _view = _View.upcoming;
  late PlannerTab _tab = widget.initialTab;
  DateTime _day = dayOf(AppUtils.now());

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  ReminderRepository get _repo => ref.read(remindersProvider.notifier);

  Future<void> _openEditor([String? id]) async {
    final deleted = await Navigator.of(context)
        .push<Reminder>(appRoute(ReminderEditScreen(reminderId: id)));
    if (deleted != null && mounted) _showDeleted(deleted);
  }

  void _snack(String text, VoidCallback undo) {
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: SnackBarAction(label: l10n.undo, onPressed: undo),
        ),
      );
  }

  void _showDeleted(Reminder r) =>
      _snack(context.l10n.reminderDeleted, () => _repo.restore(r));

  Future<void> _delete(Reminder r) async {
    await _repo.delete(r.id);
    if (mounted) _showDeleted(r);
  }

  Future<void> _toggleDone(Reminder r) async {
    HapticFeedback.selectionClick();
    if (r.done) {
      await _repo.markNotDone(r.id);
      return;
    }
    await _repo.markDone(r.id);
    if (mounted) _snack(context.l10n.markedDone, () => _repo.restore(r));
  }

  Future<void> _openTask({String? id, bool pickStart = false}) async {
    final deleted = await Navigator.of(context).push<PlannerTask>(
      appRoute(TaskEditScreen(taskId: id, day: _day, pickStart: pickStart)),
    );
    if (deleted != null && mounted) {
      _snack(
        context.l10n.taskDeleted,
        () => ref.read(tasksProvider.notifier).restore(deleted),
      );
    }
  }

  void _openAgendaItem(AgendaItem item) {
    switch (item.kind) {
      case AgendaKind.task:
        _openTask(id: item.id);
      case AgendaKind.reminder:
        _openEditor(item.id);
      case AgendaKind.alarm:
      case AgendaKind.goal:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final all = ref.watch(remindersProvider);
    final now = AppUtils.now();

    final tabs = PlannerTabs(
      active: _tab,
      onSelect: (tab) => setState(() => _tab = tab),
    );
    final planner = _tab == PlannerTab.planner;
    final children = <Widget>[
      tabs,
      Segmented<_View>(
        options: [
          (_View.upcoming, l10n.tabUpcoming),
          (_View.done, l10n.tabDone),
        ],
        selected: _view,
        onChanged: (v) => setState(() => _view = v),
      ),
    ];

    Widget card(Reminder r, {bool timeOnly = false}) => Dismissible(
      key: ValueKey(r.id),
      direction: DismissDirection.endToStart,
      background: SwipeDeleteBackground(label: l10n.delete),
      onDismissed: (_) => _delete(r),
      child: ReminderCard(
        reminder: r,
        now: now,
        timeOnly: timeOnly,
        onTap: () => _openEditor(r.id),
        onToggle: () => _toggleDone(r),
      ),
    );

    if (all.isEmpty) {
      children.add(_EmptyReminders(onAdd: _openEditor));
    } else if (_view == _View.upcoming) {
      final groups = groupUpcoming(all, now);
      if (groups.isEmpty) {
        children.add(_Hint(l10n.noRemindersBody));
      }
      for (final (group, items) in groups) {
        children.add(
          SectionLabel(switch (group) {
            ReminderGroup.overdue => l10n.overdue,
            ReminderGroup.today => l10n.today,
            ReminderGroup.tomorrow => l10n.tomorrow,
            ReminderGroup.later => l10n.later,
          }, color: group == ReminderGroup.overdue ? t.danger : null),
        );
        for (final r in items) {
          children.add(card(r, timeOnly: group == ReminderGroup.today));
        }
      }
    } else {
      final done = doneReminders(all);
      if (done.isEmpty) children.add(_Hint(l10n.noDoneReminders));
      children.addAll(done.map(card));
    }

    final padding = EdgeInsets.fromLTRB(
      16,
      planner ? 4 : 8,
      16,
      96 + MediaQuery.paddingOf(context).bottom,
    );

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        extendBody: true,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.reminders,
              subtitle: planner
                  ? plannerSubtitle(
                      context,
                      ref.watch(agendaProvider(_day)),
                      _day,
                    )
                  : l10n.upcomingCount(upcomingCount(all)),
              onBack: () => AppTabBar.leaveTab(context),
              onMenu: AppTabBar.menuOf(context),
              trailing: HeaderIconButton(
                icon: 'plus',
                label: planner ? l10n.addTask : l10n.addReminder,
                primary: true,
                onTap: planner ? () => _openTask() : _openEditor,
              ),
            ),
            Expanded(
              child: planner
                  ? SingleChildScrollView(
                      controller: _scroll,
                      padding: padding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          tabs,
                          PlannerView(
                            day: _day,
                            onDay: (d) => setState(() => _day = dayOf(d)),
                            onOpen: _openAgendaItem,
                            onOpenTask: (task) =>
                                _openTask(id: task.id, pickStart: true),
                          ),
                        ],
                      ),
                    )
                  // Lazy: only the cards on screen are built and laid out.
                  : ListView.separated(
                      controller: _scroll,
                      padding: padding,
                      itemCount: children.length,
                      itemBuilder: (_, i) => children[i],
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                    ),
            ),
          ],
        ),
        bottomNavigationBar: AppTabBar(
          active: AppTab.reminders,
          onReselect: () => scrollToTop(_scroll),
          onNewReminder: _openEditor,
        ),
      ),
    );
  }
}

/// Card: padding 14 16, gap 14: tick box, title 16/600 (done: struck
/// through, faint), then `clock` 14 with the time 13 muted (overdue:
/// danger 700) and a repeat pill.
class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.now,
    required this.onTap,
    required this.onToggle,
    this.timeOnly = false,
  });

  final Reminder reminder;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final bool timeOnly;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final r = reminder;
    final overdue = r.isOverdue(now);
    final metaColor = overdue ? t.danger : t.muted;
    final when = LocaleFormats.reminderWhen(
      context,
      r.done ? r.at : r.nextOccurrence(now),
      timeOnly: timeOnly,
      now: now,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            CheckCircle(
              done: r.done,
              label: r.done ? l10n.markNotDone : l10n.markDone,
              onTap: onToggle,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    r.title,
                    style: ts(16, FontWeight.w600, r.done ? t.faint : t.text)
                        .copyWith(
                          decoration: r.done
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: t.faint,
                        ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon('clock', size: 14, color: metaColor),
                          const SizedBox(width: 4),
                          Text(
                            when,
                            style: ts(
                              13,
                              overdue ? FontWeight.w700 : FontWeight.w400,
                              metaColor,
                            ),
                          ),
                        ],
                      ),
                      if (r.repeats)
                        _RepeatPill(
                          label: r.repeat == ReminderRepeat.daily
                              ? l10n.repeatDaily
                              : l10n.repeatWeekly,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tint pill, radius 8, padding 3 8: `repeat` 12 and the label 12/700.
class _RepeatPill extends StatelessWidget {
  const _RepeatPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: t.tint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon('repeat', size: 12, color: t.tintText),
          const SizedBox(width: 4),
          Text(label, style: ts(12, FontWeight.w700, t.tintText)),
        ],
      ),
    );
  }
}

/// Red strip behind a card while swiping it away.
class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: ts(14, FontWeight.w400, context.tokens.muted),
    ),
  );
}

/// `bell` 64, "No reminders yet", the hint and "Add reminder".
class _EmptyReminders extends StatelessWidget {
  const _EmptyReminders({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 54),
      child: Column(
        children: [
          const IconTile(icon: 'bell', size: 64, radius: 20),
          const SizedBox(height: 16),
          Text(
            l10n.noReminders,
            textAlign: TextAlign.center,
            style: ts(18, FontWeight.w700, t.text),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.noRemindersBody,
            textAlign: TextAlign.center,
            style: ts(14, FontWeight.w400, t.muted),
          ),
          const SizedBox(height: 20),
          AppButton.primary(
            label: l10n.addReminder,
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
