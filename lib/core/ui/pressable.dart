// Press feedback for anything tappable: it sinks a little while a finger is on it and springs back on
// release. Only looks: it listens to raw pointer events, so the child's own tap, long press, ripple
// or swipe keep working. A finger that starts scrolling never presses (a short wait, then any move
// past the touch slop lets go), and a quick tap still gets a brief dip.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../theme/vibra_motion.dart';

class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.scale = .96, this.enabled = true});

  /// Full-width rows: a smaller dip, so the row's edges barely move.
  const Pressable.row({super.key, required this.child, this.enabled = true}) : scale = .985;

  final Widget child;

  /// The size while pressed.
  final double scale;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  /// Before this, a finger may still turn into a scroll.
  static const _wait = Duration(milliseconds: 60);

  final _down = ValueNotifier(false);
  Timer? _timer;
  Offset? _start;

  void _onDown(PointerDownEvent e) {
    if (!widget.enabled) return;
    _start = e.position;
    _timer?.cancel();
    _timer = Timer(_wait, () => _down.value = true);
  }

  void _onMove(PointerMoveEvent e) {
    if (_start != null && (e.position - _start!).distance > kTouchSlop) _letGo();
  }

  void _onUp(PointerUpEvent e) {
    final quick = _start != null && !_down.value;
    _letGo();
    if (quick) {
      // A tap faster than the wait: dip and come back, so it still feels pressed.
      _down.value = true;
      _timer = Timer(VibraMotion.press, () => _down.value = false);
    }
  }

  void _letGo() {
    _timer?.cancel();
    _start = null;
    _down.value = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _down.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (VibraMotion.reduced(context) || !widget.enabled) return widget.child;
    return Listener(
      // The whole area, gaps included (a row's empty space presses too), without blocking what is behind.
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: (_) => _letGo(),
      child: ValueListenableBuilder<bool>(
        valueListenable: _down,
        builder: (_, down, child) => AnimatedScale(
          scale: down ? widget.scale : 1,
          duration: down ? VibraMotion.press : VibraMotion.release,
          curve: down ? Curves.easeOut : VibraMotion.springBack,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
