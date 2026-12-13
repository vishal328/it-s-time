import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/common/widgets/planner_ui.dart'
    show SwipeDeleteBackground;
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarms/alarm_edit_screen.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Toast colours from the design.
abstract final class AlarmColors {
  static const navy = Color(0xFF0F172A);
  static const green = Color(0xFF22C55E);
  static const sky = Color(0xFF38BDF8);
}

/// A save on New / Edit alarm, for the "Alarm set for…" toast and its Undo.
@immutable
class AlarmSavedEvent {
  const AlarmSavedEvent(this.alarm, {this.previous});

  final AlarmItem alarm;

  /// The alarm before an edit; null for a new one (Undo deletes it).
  final AlarmItem? previous;
}

final alarmSavedProvider = NotifierProvider<AlarmSavedNotice, AlarmSavedEvent?>(
  AlarmSavedNotice.new,
);

class AlarmSavedNotice extends Notifier<AlarmSavedEvent?> {
  @override
  AlarmSavedEvent? build() => null;

  void show(AlarmSavedEvent e) => state = e;

  void clear() => state = null;
}

/// Design "AlarmList": next alarm summary, one card per alarm and the tip.
/// The Alarms tab; also pushed on its own outside the tab shell.
class AlarmListScreen extends ConsumerStatefulWidget {
  const AlarmListScreen({super.key});

  @override
  ConsumerState<AlarmListScreen> createState() => _AlarmListScreenState();
}

class _AlarmListScreenState extends ConsumerState<AlarmListScreen> {
  final _scroll = ScrollController();
  Timer? _tick;
  AlarmSavedEvent? _toast;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    // "Next alarm in" counts down by the minute.
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
    final pending = ref.read(alarmSavedProvider);
    if (pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showToast(pending));
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _toastTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  AlarmRepository get _repo => ref.read(alarmsProvider.notifier);

  void _showToast(AlarmSavedEvent e) {
    if (!mounted) return;
    ref.read(alarmSavedProvider.notifier).clear();
    _toastTimer?.cancel();
    setState(() => _toast = e);
    _toastTimer = Timer(const Duration(seconds: 4), _hideToast);
  }

  void _hideToast() {
    _toastTimer?.cancel();
    if (mounted) setState(() => _toast = null);
  }

  void _undoSave(AlarmSavedEvent e) {
    _hideToast();
    final previous = e.previous;
    if (previous == null) {
      _repo.delete(e.alarm.id);
    } else {
      _repo.restore(previous);
    }
  }

  Future<void> _open([String? id]) => openAlarmEditor(context, id: id);

  void _delete(AlarmItem a) {
    _repo.delete(a.id);
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.alarmDeleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => _repo.restore(a),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(alarmSavedProvider, (_, e) {
      if (e != null) _showToast(e);
    });
    final t = context.tokens;
    final l10n = context.l10n;
    final alarms = ref.watch(alarmsProvider);
    final now = AppUtils.now();
    final on = alarms.where((a) => a.enabled).length;
    final next = nextAlarmOf(alarms, now);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        extendBody: true,
        body: Stack(
          children: [
            Column(
              children: [
                ScreenHeader(
                  title: l10n.alarms,
                  subtitle: l10n.onOffCount(on, alarms.length - on),
                  onBack: () => AppTabBar.leaveTab(context),
                  onMenu: AppTabBar.menuOf(context),
                  trailing: HeaderIconButton(
                    icon: 'plus',
                    label: l10n.addAlarm,
                    primary: true,
                    onTap: _open,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 96 + bottom),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        NextAlarmCard(next: next, now: now),
                        for (final a in alarms)
                          Dismissible(
                            key: ValueKey(a.id),
                            direction: DismissDirection.endToStart,
                            background: SwipeDeleteBackground(
                              label: l10n.delete,
                            ),
                            onDismissed: (_) => _delete(a),
                            child: AlarmCard(
                              alarm: a,
                              now: now,
                              onTap: () => _open(a.id),
                              onToggle: (v) => _repo.setEnabled(a.id, v),
                            ),
                          ),
                        if (alarms.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              l10n.alarmSwipeTip,
                              textAlign: TextAlign.center,
                              style: ts(13, FontWeight.w400, t.muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 124,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, .3),
                      end: Offset.zero,
                    ).animate(a),
                    child: child,
                  ),
                ),
                child: _toast == null
                    ? const SizedBox.shrink()
                    : AlarmSavedToast(
                        key: ValueKey(_toast),
                        event: _toast!,
                        now: now,
                        onUndo: () => _undoSave(_toast!),
                      ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppTabBar(
          active: AppTab.alarms,
          onReselect: () => scrollToTop(_scroll),
        ),
      ),
    );
  }
}

/// Hero card: `alarm` box, "Next alarm in", "9 h 32 min" and
/// "Wake up · Tomorrow, 6:30 AM"; "No alarms on" with none on.
class NextAlarmCard extends StatelessWidget {
  const NextAlarmCard({super.key, required this.next, required this.now});

  final NextAlarm? next;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    const white = AppColors.white;
    final n = next;
    final r = BorderRadius.circular(22);
    return Semantics(
      container: true,
      child: Container(
        decoration: BoxDecoration(color: t.hero, borderRadius: r),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -40,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: white.withValues(alpha: .08),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                spacing: 14,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const AppIcon('alarm', size: 24, color: white),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n == null ? l10n.noAlarmsOn : l10n.nextAlarmIn,
                          style: ts(13, FontWeight.w400, t.heroMuted),
                        ),
                        if (n != null) ...[
                          Text(
                            AlarmFormat.left(l10n, now, n.at),
                            style: ts(22, FontWeight.w800, white, height: 1.3),
                          ),
                          Text(
                            AlarmFormat.nextLine(context, n.alarm, n.at, now),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ts(13, FontWeight.w400, AppColors.lightBlue),
                          ),
                        ],
                      ],
                    ),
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

/// Time 34/700 with "AM" and the label on its baseline, then the day dots
/// (or "Today only" / "Tomorrow"), and the switch.
class AlarmCard extends StatelessWidget {
  const AlarmCard({
    super.key,
    required this.alarm,
    required this.now,
    required this.onTap,
    required this.onToggle,
  });

  final AlarmItem alarm;
  final DateTime now;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final on = alarm.enabled;
    final ft = LocaleFormats.time(context, AlarmFormat.timeOf(alarm, now));
    final timeColor = on ? t.text : t.faint;
    final label = AlarmFormat.label(l10n, alarm);
    final period = ts(15, FontWeight.w700, timeColor);
    final String when;
    if (alarm.repeats) {
      final names = AlarmFormat.dayNames(context);
      when = [for (final d in alarm.days.toList()..sort()) names[d - 1]]
          .join(', ');
    } else {
      when = AlarmFormat.onceText(context, alarm, now);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: '${ft.text}, $label, $when',
                excludeSemantics: true,
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      spacing: 6,
                      children: [
                        if (ft.period != null && ft.periodFirst)
                          Text(ft.period!, style: period),
                        Text(
                          ft.digits,
                          style: ts(
                            34,
                            FontWeight.w700,
                            timeColor,
                            height: 1.1,
                          ),
                        ),
                        if (ft.trailing != null)
                          Text(ft.trailing!, style: period),
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(14, FontWeight.w600, t.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (alarm.repeats)
                      DayDots(days: alarm.days, on: on)
                    else
                      Text(when, style: ts(13, FontWeight.w400, t.muted)),
                  ],
                ),
              ),
            ),
            AppSwitch(value: on, onChanged: onToggle, label: label),
          ],
        ),
      ),
    );
  }
}

/// Seven 20×20 squares, radius 6, letters 10/700: a day it rings (while
/// on) is tint with tintText, the rest transparent with faint letters.
class DayDots extends StatelessWidget {
  const DayDots({super.key, required this.days, required this.on});

  final Set<int> days;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final letters = AlarmFormat.dayLetters(context);
    return Row(
      spacing: 4,
      children: [
        for (var d = 1; d <= 7; d++)
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on && days.contains(d) ? t.tint : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              letters[d - 1],
              style: ts(
                10,
                FontWeight.w700,
                on && days.contains(d) ? t.tintText : t.faint,
                height: 1,
              ),
            ),
          ),
      ],
    );
  }
}

/// Navy toast: green `check` circle, "Alarm set for 6:30 AM, in
/// 9 h 32 min" and "Undo" in sky.
class AlarmSavedToast extends StatelessWidget {
  const AlarmSavedToast({
    super.key,
    required this.event,
    required this.now,
    required this.onUndo,
  });

  final AlarmSavedEvent event;
  final DateTime now;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Saved alarms are on, so there is always a next time.
    final at =
        event.alarm.nextRing(now) ?? AlarmFormat.timeOf(event.alarm, now);
    final text = l10n.alarmSetFor(
      LocaleFormats.formatTime(context, at),
      AlarmFormat.left(l10n, now, at),
    );
    return Semantics(
      liveRegion: true,
      child: Material(
        color: AlarmColors.navy,
        borderRadius: BorderRadius.circular(16),
        elevation: 6,
        shadowColor: const Color(0x400F172A),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            spacing: 12,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AlarmColors.green,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  'check',
                  size: 16,
                  strokeWidth: 3,
                  color: AppColors.white,
                ),
              ),
              Expanded(
                child: Text(
                  text,
                  style: ts(14, FontWeight.w600, AppColors.white, height: 1.35),
                ),
              ),
              TextButton(
                onPressed: onUndo,
                style: TextButton.styleFrom(
                  foregroundColor: AlarmColors.sky,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(48, 40),
                ),
                child: Text(
                  l10n.undo,
                  style: ts(14, FontWeight.w700, AlarmColors.sky),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
