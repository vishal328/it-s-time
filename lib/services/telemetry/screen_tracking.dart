import 'package:flutter/material.dart';
import 'package:its_time/services/telemetry/telemetry.dart';

/// Screen names for analytics, by widget type. Keyed by [Type], not by
/// `runtimeType.toString()`, so names stay right in obfuscated builds.
/// A screen missing here is reported by its class name in debug and as
/// `screen` in release; add it when you add a screen.
abstract final class ScreenNames {
  static final _byType = <Type, String>{};

  /// Called once at startup with every screen (see `screen_registry.dart`).
  static void register(Map<Type, String> names) => _byType.addAll(names);

  static String of(Widget screen) =>
      _byType[screen.runtimeType] ??
      (const bool.fromEnvironment('dart.vm.product')
          ? 'screen'
          : screen.runtimeType.toString());

  /// The name used for the tab shell route; the shown tab is logged instead.
  static const shell = 'main_shell';

  /// Called when the tab shell is visible again (a page on top closed).
  static VoidCallback? onShellVisible;
}

/// A page route named after [screen], so [ScreenObserver] can log it.
MaterialPageRoute<T> appRoute<T>(
  Widget screen, {
  bool fullscreenDialog = false,
}) => MaterialPageRoute<T>(
  settings: RouteSettings(name: ScreenNames.of(screen)),
  fullscreenDialog: fullscreenDialog,
  builder: (_) => screen,
);

/// Logs a `screen_view` whenever a named route becomes the top one:
/// pushed, or uncovered by a pop. Sheets and dialogs count only when
/// they're given a name (`routeSettings: RouteSettings(name: ...)`).
class ScreenObserver extends NavigatorObserver {
  void _show(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name == null) return;
    // '/' is the app's first route: the tab shell (or the first-run
    // splash, which logs itself).
    if (name == ScreenNames.shell || name == '/') {
      ScreenNames.onShellVisible?.call();
      return;
    }
    Telemetry.screen(name);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _show(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _show(previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _show(newRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _show(previousRoute);
}
