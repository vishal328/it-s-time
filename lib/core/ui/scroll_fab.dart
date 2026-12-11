// A floating button over a scrolling page that gets out of the way: it slides away while the page
// scrolls down (reading) and comes back on the way up or at the end, so it never sits on a row the
// person is reading. [showAfter]: hidden until the page has scrolled that far (Explore's button only
// appears once its "What's on your mind?" card has scrolled off, so the two never show together).
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class ScrollFab extends StatefulWidget {
  const ScrollFab({super.key, required this.body, required this.fab, this.right = 18, this.bottom = 18, this.showAfter = 0});

  final Widget body;
  final Widget fab;
  final double right;

  /// Above the bottom inset (Home's tab bar included).
  final double bottom;
  final double showAfter;

  @override
  State<ScrollFab> createState() => _ScrollFabState();
}

class _ScrollFabState extends State<ScrollFab> {
  late final _visible = ValueNotifier(widget.showAfter <= 0);

  /// Distance scrolled in the current direction (down positive); a short run in the other direction
  /// resets it, so a finger's lift-off jitter does not flip the button.
  double _run = 0;
  bool _down = false;

  /// How far the page must scroll one way before the button reacts.
  static const _threshold = 24.0;

  @override
  void dispose() {
    _visible.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    // The page's own vertical list only (not chip rows or nested lists).
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollUpdateNotification && n.scrollDelta != null && n.scrollDelta != 0) {
      final d = n.scrollDelta!;
      if (d.sign != _run.sign) _run = 0;
      _run += d;
      if (_run > _threshold) _down = true;
      if (_run < -_threshold) _down = false;
    }
    final m = n.metrics;
    // No threshold (Home): always past it, also at the very top or in the pull-to-refresh bounce, where
    // pixels is 0 or below.
    final past = widget.showAfter <= 0 || m.pixels > widget.showAfter;
    final atEnd = m.extentAfter < 1 && m.pixels > 0;
    _show(past && (!_down || atEnd));
    return false;
  }

  bool? _pending;

  /// A list that corrects its offset while laying out sends scroll events mid-frame: the button
  /// follows right after that frame (rebuilding inside it is not allowed).
  void _show(bool v) {
    if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      _visible.value = v;
      return;
    }
    final first = _pending == null;
    _pending = v;
    if (!first) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final next = _pending;
      _pending = null;
      if (mounted && next != null) _visible.value = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = widget.bottom + MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.body),
        Positioned(
          right: widget.right,
          bottom: bottom,
          child: ValueListenableBuilder<bool>(
            valueListenable: _visible,
            builder: (context, show, child) => IgnorePointer(
              ignoring: !show,
              child: AnimatedSlide(
                offset: show ? Offset.zero : const Offset(0, .4),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: AnimatedScale(
                  scale: show ? 1 : .6,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(opacity: show ? 1 : 0, duration: const Duration(milliseconds: 180), child: child),
                ),
              ),
            ),
            child: widget.fab,
          ),
        ),
      ],
    );
  }
}
