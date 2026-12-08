// iOS page transitions with "swipe back from anywhere": like iOS 26, a screen can be dragged away to the
// right from any point, not only from the 20 px left edge that Flutter's Cupertino route uses. The look
// is the standard Cupertino slide (parallax, shadow, linear while the finger drives it).
//
// It drives the route through its public back-gesture hooks (the ones Android predictive back uses), so
// PopScope, the first route and fullscreen dialogs behave as with the built-in gesture: no swipe where
// a pop would not happen. Horizontal scrollers and swipe actions inside the page win their own drags,
// because the page's recognizer joins the gesture arena after its descendants.
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';

class SwipeBackPageTransitionsBuilder extends PageTransitionsBuilder {
  const SwipeBackPageTransitionsBuilder();

  @override
  DelegatedTransitionBuilder? get delegatedTransition => CupertinoPageTransition.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.fullscreenDialog) {
      return CupertinoFullscreenDialogTransition(
        primaryRouteAnimation: animation,
        secondaryRouteAnimation: secondaryAnimation,
        linearTransition: false,
        child: child,
      );
    }
    return CupertinoPageTransition(
      primaryRouteAnimation: animation,
      secondaryRouteAnimation: secondaryAnimation,
      linearTransition: route.popGestureInProgress,
      child: _SwipeBack(route: route, child: child),
    );
  }
}

class _SwipeBack extends StatefulWidget {
  const _SwipeBack({required this.route, required this.child});
  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<_SwipeBack> createState() => _SwipeBackState();
}

class _SwipeBackState extends State<_SwipeBack> {
  late final HorizontalDragGestureRecognizer _drag = HorizontalDragGestureRecognizer(debugOwner: this)
    ..onStart = _start
    ..onUpdate = _update
    ..onEnd = _end
    ..onCancel = _cancel;

  /// 1: the page fully in place; 0: dragged off. Null when no swipe is running.
  double? _value;

  PageRoute<dynamic> get _route => widget.route;

  double _width() => context.size?.width ?? MediaQuery.sizeOf(context).width;

  double _logical(double v) => Directionality.of(context) == TextDirection.rtl ? -v : v;

  void _start(DragStartDetails _) {
    if (!_route.popGestureEnabled || !_route.isCurrent) return;
    _value = 1;
    _route.handleStartBackGesture(progress: 1);
  }

  void _update(DragUpdateDetails d) {
    final v = _value;
    if (v == null) return;
    _value = (v - _logical(d.primaryDelta! / _width())).clamp(0.0, 1.0);
    _route.handleUpdateBackGestureProgress(progress: _value!);
  }

  void _end(DragEndDetails d) {
    final v = _value;
    if (v == null) return;
    _value = null;
    final velocity = _logical(d.velocity.pixelsPerSecond.dx / _width());
    // A flick decides on its own; otherwise past halfway goes back (as UIKit does).
    final pop = velocity.abs() >= 1 ? velocity > 0 : v < .5;
    if (!pop) {
      _route.handleCancelBackGesture();
      return;
    }
    final navigator = _route.navigator;
    if (navigator == null) return;
    // Popping reverses the route's animation from where the finger left it; the gesture counts as
    // running until that finishes, so the slide stays linear and nothing else can start meanwhile.
    final animation = _route.animation;
    navigator.pop();
    if (animation != null && animation.isAnimating) {
      late final AnimationStatusListener done;
      done = (status) {
        if (status.isAnimating) return;
        animation.removeStatusListener(done);
        if (navigator.mounted) navigator.didStopUserGesture();
      };
      animation.addStatusListener(done);
    } else {
      navigator.didStopUserGesture();
    }
  }

  void _cancel() {
    if (_value == null) return;
    _value = null;
    _route.handleCancelBackGesture();
  }

  @override
  void dispose() {
    _drag.dispose();
    if (_value != null) {
      final navigator = _route.navigator;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator?.mounted ?? false) navigator!.didStopUserGesture();
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        if (_route.popGestureEnabled) _drag.addPointer(e);
      },
      child: widget.child,
    );
  }
}
