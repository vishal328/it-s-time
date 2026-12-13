import 'package:its_time/modules/location_alarms/location_flow.dart';

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/main_shell.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarms/alarm_edit_screen.dart';
import 'package:its_time/modules/notes/note_editor_screen.dart';
import 'package:its_time/modules/quick_add/quick_add_sheet.dart';
import 'package:its_time/modules/reminders/reminder_edit_screen.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

enum AppTab { home, alarms, reminders, notes }

/// For "tap the active tab again": animate a tab screen's list to the top.
void scrollToTop(ScrollController controller) {
  if (!controller.hasClients) return;
  controller.animateTo(
    0,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );
}

/// Design "Tab bar options", option D "Glass dock and separate +": a
/// frosted dock with the four tabs on the left (icons only, a dot under
/// the active one) and the + on its own on the right.
///
/// Put it in `Scaffold.bottomNavigationBar` with `extendBody: true`; it
/// only takes taps on the dock and the +. Hidden while the keyboard is up.
///
/// Inside a [MainShell] the shell draws the one real bar, which stays put
/// while tabs switch; a tab screen's own bar then only keeps an empty slot
/// of the same size and lends the shell its callbacks.
class AppTabBar extends StatefulWidget {
  const AppTabBar({
    super.key,
    required this.active,
    this.onReselect,
    this.onNewNote,
    this.onNewReminder,
  }) : _isShellBar = false;

  /// The [MainShell]'s own bar.
  const AppTabBar.shell({super.key, required AppTab this.active})
    : onReselect = null,
      onNewNote = null,
      onNewReminder = null,
      _isShellBar = true;

  /// Null on screens reached from the drawer (Goals): no tab is lit.
  final AppTab? active;

  /// Tapping the active tab again (scroll the screen to the top).
  final VoidCallback? onReselect;

  /// Quick add → Note. Defaults to pushing a new note's editor.
  final VoidCallback? onNewNote;

  /// Quick add → Reminder. Defaults to pushing a new reminder's editor.
  final VoidCallback? onNewReminder;

  final bool _isShellBar;

  /// Dock and + height.
  static const height = 62.0;

  /// Gap under the bar: 18, or the home indicator inset + 4 if larger.
  static double bottomGap(BuildContext context) =>
      math.max(18, MediaQuery.paddingOf(context).bottom + 4);

  /// Tab width and gap for [width] (the row between the 20 px margins).
  /// The design's 52 and 8 when they fit with a 12 px gap before the +;
  /// on narrower phones the gap shrinks first, then the tabs (not below 44).
  static (double, double) dockMetrics(double width) {
    const tabs = 4, gaps = 3, fixed = 14 * 2 + 2.0;
    final room = width - height - 12 - fixed;
    var gap = 8.0, tab = 52.0;
    var over = tabs * tab + gaps * gap - room;
    if (over > 0) {
      gap = math.max(0, gap - over / gaps);
      over = tabs * tab + gaps * gap - room;
    }
    if (over > 0) tab = math.max(44, tab - over / tabs);
    return (tab, gap);
  }

  /// The Quick add sheet and what its choice opens. Home's top-bar + and
  /// the bar's + both use it; a tab screen can take over New note / New
  /// reminder (read after the sheet closes).
  static Future<void> quickAdd(
    BuildContext context, {
    VoidCallback? Function()? onNewNote,
    VoidCallback? Function()? onNewReminder,
  }) async {
    HapticFeedback.lightImpact();
    final navigator = Navigator.of(context);
    final action = await showQuickAddSheet(context);
    if (action == null || !context.mounted) return;
    switch (action) {
      case QuickAddAction.note:
        final custom = onNewNote?.call();
        if (custom != null) {
          custom();
        } else {
          navigator.push(appRoute<void>(const NoteEditorScreen()));
        }
      case QuickAddAction.stopwatch:
        AppNavigation.openStopwatch(context);
      case QuickAddAction.compass:
        AppNavigation.openCompass(context);
      case QuickAddAction.reminder:
        final custom = onNewReminder?.call();
        if (custom != null) {
          custom();
        } else {
          navigator.push(appRoute<void>(const ReminderEditScreen()));
        }
      case QuickAddAction.locationAlarm:
        LocationFlow.start(context);
      case QuickAddAction.alarm:
        openAlarmEditor(context);
    }
  }

  /// A tab screen's header Menu: opens the drawer inside the shell; null
  /// outside it (the header then shows Back).
  static VoidCallback? menuOf(BuildContext context) {
    return MainShell.of(context)?.openDrawer;
  }

  /// A tab screen's header Back: inside the shell, back to the Home tab;
  /// otherwise pop.
  static void leaveTab(BuildContext context) {
    final shell = MainShell.of(context);
    if (shell != null) {
      shell.select(AppTab.home);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  State<AppTabBar> createState() => AppTabBarState();
}

class AppTabBarState extends State<AppTabBar> {
  MainShellState? _shell;

  /// A tab screen's bar inside the shell: draws only the slot.
  bool get _isSlot => _shell != null && !widget._isShellBar;

  @override
  void initState() {
    super.initState();
    _shell = MainShell.of(context);
    _attach();
  }

  @override
  void didUpdateWidget(AppTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _detach(oldWidget.active);
      _attach();
    }
  }

  @override
  void dispose() {
    _detach(widget.active);
    super.dispose();
  }

  void _attach() {
    final tab = widget.active;
    if (_isSlot && tab != null) _shell!.attach(tab, this);
  }

  void _detach(AppTab? tab) {
    if (_isSlot && tab != null) _shell!.detach(tab, this);
  }

  /// Callbacks of the shown tab's screen when this is the shell's bar.
  AppTabBar get _source {
    if (!widget._isShellBar) return widget;
    return _shell?.barOf(widget.active!) ?? widget;
  }

  void _onTab(BuildContext context, AppTab tab) {
    // In the app: switch the shell's tab, closing anything pushed on top.
    final shell = MainShell.current;
    if (shell != null) {
      HapticFeedback.selectionClick();
      Navigator.of(context).popUntil((r) => r.isFirst);
      shell.select(tab);
      return;
    }
    // Standalone (no shell): tabs are pages on top of Home.
    if (tab == widget.active) {
      widget.onReselect?.call();
      return;
    }
    switch (tab) {
      case AppTab.home:
        Navigator.of(context).popUntil((r) => r.isFirst);
      case AppTab.notes:
        final navigator = Navigator.of(context)..popUntil((r) => r.isFirst);
        AppNavigation.openNotes(navigator.context);
      case AppTab.reminders:
        final navigator = Navigator.of(context)..popUntil((r) => r.isFirst);
        AppNavigation.openReminders(navigator.context);
      case AppTab.alarms:
        final navigator = Navigator.of(context)..popUntil((r) => r.isFirst);
        AppNavigation.openAlarms(navigator.context);
    }
  }

  Future<void> _quickAdd(BuildContext context) => AppTabBar.quickAdd(
    context,
    onNewNote: () => _source.onNewNote,
    onNewReminder: () => _source.onNewReminder,
  );

  @override
  Widget build(BuildContext context) {
    if (_isSlot) {
      // Same footprint as the real bar, so the screen lays out as before.
      return _HideWithKeyboard(
        child: SizedBox(
          height: AppTabBar.height + AppTabBar.bottomGap(context),
        ),
      );
    }
    return _HideWithKeyboard(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, AppTabBar.bottomGap(context)),
        child: SizedBox(
          height: AppTabBar.height,
          child: LayoutBuilder(
            builder: (context, box) {
              final (tabWidth, gap) = AppTabBar.dockMetrics(box.maxWidth);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The dock takes the room left of the +, so the gap
                  // between them stays 12 on every phone width.
                  Expanded(
                    child: _Dock(
                      active: widget.active,
                      tabWidth: tabWidth,
                      gap: gap,
                      onTab: (t) => _onTab(context, t),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _PlusButton(onTap: () => _quickAdd(context)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Hides [child] while the keyboard is up. The Scaffold strips the
/// keyboard inset from its bottom bar, so this watches the window metrics.
class _HideWithKeyboard extends StatefulWidget {
  const _HideWithKeyboard({required this.child});

  final Widget child;

  @override
  State<_HideWithKeyboard> createState() => _HideWithKeyboardState();
}

class _HideWithKeyboardState extends State<_HideWithKeyboard>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => setState(() {});

  @override
  Widget build(BuildContext context) => View.of(context).viewInsets.bottom > 0
      ? const SizedBox.shrink()
      : widget.child;
}

/// Frosted dock: height 62, radius 22, 1px border, padding 0 14 (top 8
/// inside each tab), tabs 52 wide spread evenly (at least 8 apart). It
/// fills the row up to 12 px before the +.
class _Dock extends StatelessWidget {
  const _Dock({
    required this.active,
    required this.onTab,
    required this.tabWidth,
    required this.gap,
  });

  final AppTab? active;
  final double tabWidth;
  final double gap;
  final ValueChanged<AppTab> onTab;

  static const _radius = 22.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final tabs = [
      (AppTab.home, 'home', l10n.home),
      (AppTab.alarms, 'alarm', l10n.alarms),
      (AppTab.reminders, 'bell', l10n.reminders),
      (AppTab.notes, 'note', l10n.notes),
    ];
    final radius = BorderRadius.circular(_radius);
    return RepaintBoundary(
      child: CustomPaint(
        // Shadow outside the glass only, as CSS box-shadow draws it; a
        // normal BoxShadow would show through the see-through fill.
        painter: _OutsetShadowPainter(
          radius: _radius,
          shadow: BoxShadow(
            color: t.isDark ? const Color(0x73000000) : const Color(0x240F172A),
            offset: const Offset(0, 10),
            blurRadius: 30,
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: t.isDark
                    ? const Color(0xB8141E33)
                    : const Color(0xB8FFFFFF),
                borderRadius: radius,
                border: Border.all(color: t.border),
              ),
              child: Row(
                // Tabs spread evenly over the dock's width; [gap] is the
                // least space between them.
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < tabs.length; i++) ...[
                    if (i > 0) SizedBox(width: gap),
                    _DockTab(
                      width: tabWidth,
                      icon: tabs[i].$2,
                      label: tabs[i].$3,
                      active: tabs[i].$1 == active,
                      onTap: () => onTab(tabs[i].$1),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 52 wide, full height: icon 23 (text colour, stroke 2.3 when active;
/// muted, stroke 2 otherwise), gap 5, dot 5 in primary when active.
class _DockTab extends StatelessWidget {
  const _DockTab({
    required this.width,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final double width;
  final String icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  static const _duration = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: active ? t.text : t.muted),
                    duration: _duration,
                    builder: (_, color, _) => AppIcon(
                      icon,
                      size: 23,
                      strokeWidth: active ? 2.3 : 2,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 5),
                  AnimatedOpacity(
                    opacity: active ? 1 : 0,
                    duration: _duration,
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: t.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 62 × 62, radius 22, gradient #2563EB → #38BDF8 (135°), `plus` 31 white
/// stroke 2.6. Shrinks to 0.94 while pressed.
class _PlusButton extends StatefulWidget {
  const _PlusButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_PlusButton> createState() => _PlusButtonState();
}

class _PlusButtonState extends State<_PlusButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: context.l10n.quickAdd,
    excludeSemantics: true,
    child: GestureDetector(
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.94 : 1,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: AppTabBar.height,
          height: AppTabBar.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.accentSky],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x662563EB),
                offset: Offset(0, 8),
                blurRadius: 18,
              ),
            ],
          ),
          child: const AppIcon(
            'plus',
            size: 31,
            strokeWidth: 2.6,
            color: AppColors.white,
          ),
        ),
      ),
    ),
  );
}

/// Paints [shadow] around a rounded rect, but not under it.
class _OutsetShadowPainter extends CustomPainter {
  _OutsetShadowPainter({required this.radius, required this.shadow});

  final double radius;
  final BoxShadow shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(shadow.blurRadius * 3))
      ..addRRect(rrect);
    canvas
      ..save()
      ..clipPath(outside)
      ..drawRRect(rrect.shift(shadow.offset), shadow.toPaint())
      ..restore();
  }

  @override
  bool shouldRepaint(_OutsetShadowPainter old) =>
      old.radius != radius || old.shadow != shadow;
}
