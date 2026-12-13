import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/drawer_data.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/home_drawer.dart';
import 'package:its_time/modules/notes/notes_list_screen.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';
import 'package:its_time/services/telemetry/telemetry.dart';

/// The app after first run: Home, Alarms, Reminders and Notes as tabs under one
/// bottom bar that stays put. Switching tabs cross-fades in place (no page
/// push) and every visited tab keeps its state and scroll position.
///
/// Each tab screen still declares its own [AppTabBar]: inside the shell it
/// draws only an empty slot of the same size (so lists and snack bars sit
/// above the bar as before) and hands its callbacks to the shell's bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialTab = AppTab.home});

  final AppTab initialTab;

  /// The shell above [context], if any.
  static MainShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<MainShellState>();

  /// The running shell, for opening a tab from outside it (a screen pushed
  /// on top, the drawer, a notification).
  static MainShellState? get current {
    final s = MainShellState._current;
    return s != null && s.mounted ? s : null;
  }

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  static MainShellState? _current;

  late AppTab _tab = widget.initialTab;
  late final Set<AppTab> _visited = {_tab};
  final _bars = <AppTab, AppTabBarState>{};

  /// Each tab has its own snack bars: the tabs' Scaffolds share one route,
  /// so a single messenger would show every snack bar on all of them.
  final _messengers = {
    for (final t in AppTab.values) t: GlobalKey<ScaffoldMessengerState>(),
  };

  /// Rebuilds Reminders when it must open on a given inner tab.
  Key _remindersKey = UniqueKey();
  PlannerTab _remindersTab = PlannerTab.reminders;

  AppTab get tab => _tab;

  final _scaffold = GlobalKey<ScaffoldState>();

  /// The drawer belongs to the shell, so it opens over the tab bar too.
  void openDrawer() => _scaffold.currentState?.openDrawer();

  void closeDrawer() => _scaffold.currentState?.closeDrawer();

  /// Snack bars for the shown tab.
  ScaffoldMessengerState? get messenger => _messengers[_tab]!.currentState;

  @override
  void initState() {
    super.initState();
    _current = this;
    ScreenNames.onShellVisible = _logTab;
    _logTab();
  }

  @override
  void dispose() {
    if (identical(_current, this)) _current = null;
    if (ScreenNames.onShellVisible == _logTab) {
      ScreenNames.onShellVisible = null;
    }
    super.dispose();
  }

  /// Tabs aren't routes: the shown one is logged as the screen.
  void _logTab() => Telemetry.screen(switch (_tab) {
    AppTab.home => 'home',
    AppTab.alarms => 'alarm_list',
    AppTab.reminders => 'reminder_list',
    AppTab.notes => 'notes_list',
  });

  /// Shows [tab]. Tapping the shown tab again calls its reselect (scroll to
  /// the top). [planner] opens Reminders on its Planner tab.
  void select(AppTab tab, {bool? planner}) {
    if (planner != null) {
      final inner = planner ? PlannerTab.planner : PlannerTab.reminders;
      if (inner != _remindersTab || !_visited.contains(AppTab.reminders)) {
        _remindersTab = inner;
        _remindersKey = UniqueKey();
      }
    }
    if (tab == _tab) {
      if (planner == null) _bars[tab]?.widget.onReselect?.call();
      setState(() {});
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tab = tab;
      _visited.add(tab);
    });
    _logTab();
  }

  /// The tab screens' bars register here, so the shell's bar can use their
  /// reselect and Quick add callbacks.
  void attach(AppTab tab, AppTabBarState bar) => _bars[tab] = bar;

  void detach(AppTab tab, AppTabBarState bar) {
    if (identical(_bars[tab], bar)) _bars.remove(tab);
  }

  AppTabBar? barOf(AppTab tab) => _bars[tab]?.widget;

  Widget _screen(AppTab tab) =>
      ScaffoldMessenger(key: _messengers[tab], child: _tabScreen(tab));

  Widget _tabScreen(AppTab tab) => switch (tab) {
    AppTab.home => const HomeScreen(),
    AppTab.reminders => ReminderListScreen(
      key: _remindersKey,
      initialTab: _remindersTab,
    ),
    AppTab.notes => const NotesListScreen(),
    AppTab.alarms => const AlarmListScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back on another tab returns to Home first.
      canPop: _tab == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) select(AppTab.home);
      },
      child: Scaffold(
        key: _scaffold,
        backgroundColor: context.tokens.bg,
        drawerScrimColor: context.tokens.scrim,
        drawer: HomeDrawer(
          active: switch (_tab) {
            AppTab.home => DrawerDestination.home,
            AppTab.alarms => DrawerDestination.alarms,
            AppTab.reminders => DrawerDestination.reminders,
            AppTab.notes => DrawerDestination.notes,
          },
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            for (final t in AppTab.values)
              if (_visited.contains(t) && t != _tab)
                _TabPage(key: ValueKey(t), active: false, child: _screen(t)),
            _TabPage(key: ValueKey(_tab), active: true, child: _screen(_tab)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppTabBar.shell(active: _tab),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tab: fades and lifts slightly in when shown, fades out when left,
/// then goes offstage (kept alive, tickers paused, no taps or focus).
class _TabPage extends StatefulWidget {
  const _TabPage({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_TabPage> createState() => _TabPageState();
}

class _TabPageState extends State<_TabPage>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 220);

  late final _controller = AnimationController(
    vsync: this,
    duration: _duration,
    value: widget.active ? 1 : 0,
  )..addStatusListener((_) => setState(() {}));

  late final _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
    reverseCurve: const Interval(0.4, 1, curve: Curves.easeIn),
  );

  late final _scale = Tween<double>(
    begin: 0.98,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void didUpdateWidget(_TabPage old) {
    super.didUpdateWidget(old);
    if (widget.active != old.active) {
      widget.active ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hidden = !widget.active && _controller.isDismissed;
    return Offstage(
      offstage: hidden,
      child: TickerMode(
        enabled: widget.active,
        child: ExcludeFocus(
          excluding: !widget.active,
          child: IgnorePointer(
            ignoring: !widget.active,
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(scale: _scale, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
