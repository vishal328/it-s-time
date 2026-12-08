// Android draws the app edge to edge: the system navigation bar is transparent and the page runs
// under it. With gesture navigation that is a thin handle and looks right, but with the 3-button bar
// (48 dp) lists scroll visibly behind the buttons. Every page (each route in router.dart) therefore
// paints a solid band (the page background) behind a button bar. It is drawn inside the page's route,
// so sheets, dialogs and their scrims still cover it, and it moves with the page.
//
// A full-bleed screen (the gradient welcome screen) opts out with NavBarColor(color: Colors.transparent).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// The bottom inset above which the system bar is the 3-button bar (gesture handles are 16-32 dp).
const _buttonBarMin = 36.0;

/// True on Android with the 3-button navigation bar.
bool hasButtonNavBar(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.android && MediaQuery.viewPaddingOf(context).bottom >= _buttonBarMin;

/// Wraps a page: a band behind the 3-button navigation bar.
class NavBarBackdrop extends StatefulWidget {
  const NavBarBackdrop({super.key, required this.child});
  final Widget child;

  @override
  State<NavBarBackdrop> createState() => _NavBarBackdropState();
}

class _NavBarBackdropState extends State<NavBarBackdrop> {
  /// Set by a NavBarColor in the page; null: the page background.
  final _color = ValueNotifier<Color?>(null);

  @override
  void dispose() {
    _color.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // The page's default system bars: icons that read on the theme's background, and no system tint
    // (a screen with its own style, e.g. the welcome gradient or a chat header, sets it deeper and wins).
    // Without it the bars keep whatever the previous screen set (white icons on a light page).
    final page = AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: _NavBarScope(color: _color, child: widget.child),
    );
    if (!hasButtonNavBar(context)) return page;
    final height = MediaQuery.viewPaddingOf(context).bottom;
    final bg = context.colors.bg;
    return Stack(
      children: [
        page,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: height,
          child: IgnorePointer(
            child: ValueListenableBuilder<Color?>(
              valueListenable: _color,
              builder: (_, color, _) {
                final band = color ?? bg;
                // The buttons' colour follows the band (a full-bleed page: light, over its own colours), and
                // Android's own translucent contrast layer is off, so the band shows as painted.
                final light = band.a == 0 || ThemeData.estimateBrightnessForColor(band) == Brightness.dark;
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle(
                    systemNavigationBarColor: Colors.transparent,
                    systemNavigationBarDividerColor: Colors.transparent,
                    systemNavigationBarContrastEnforced: false,
                    systemNavigationBarIconBrightness: light ? Brightness.light : Brightness.dark,
                  ),
                  child: ColoredBox(key: const Key('nav-bar-backdrop'), color: band),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _NavBarScope extends InheritedWidget {
  const _NavBarScope({required this.color, required super.child});
  final ValueNotifier<Color?> color;

  @override
  bool updateShouldNotify(_NavBarScope old) => old.color != color;
}

/// Sets the colour of the band behind the 3-button bar for the page it is in (Colors.transparent: no
/// band, for full-bleed screens).
class NavBarColor extends StatefulWidget {
  const NavBarColor({super.key, required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  State<NavBarColor> createState() => _NavBarColorState();
}

class _NavBarColorState extends State<NavBarColor> {
  ValueNotifier<Color?>? _target;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _target = context.dependOnInheritedWidgetOfExactType<_NavBarScope>()?.color;
    _apply();
  }

  @override
  void didUpdateWidget(NavBarColor old) {
    super.didUpdateWidget(old);
    if (old.color != widget.color) _apply();
  }

  // After the frame: the band is an ancestor and has already built this frame.
  void _apply() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _target?.value = widget.color;
  });

  @override
  void dispose() {
    final target = _target;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        target?.value = null;
      } on FlutterError {
        // The page went with it.
      }
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
