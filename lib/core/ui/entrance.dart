// How content arrives:
// - FadeSwitch crossfades between a screen's states (loading, empty, error, the list) with a small
//   rise, instead of the new state popping in.
// - EntranceGroup + Entrance: when a list first shows, its first rows rise in one after another. Only
//   in the first moment after the group appears: rows scrolled into view later, pages loaded further
//   down and pull-to-refresh just show.
// Under "remove animations" everything simply shows.
import 'package:flutter/widgets.dart';

import '../theme/vibra_motion.dart';

/// Crossfades to [child] whenever [state] changes (e.g. 'loading', 'empty', 'list').
class FadeSwitch extends StatelessWidget {
  const FadeSwitch({super.key, required this.state, required this.child, this.alignment = Alignment.topCenter});
  final Object state;
  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    if (VibraMotion.reduced(context)) return child;
    return AnimatedSwitcher(
      duration: VibraMotion.medium,
      reverseDuration: VibraMotion.fast,
      switchInCurve: VibraMotion.enter,
      switchOutCurve: VibraMotion.exit,
      layoutBuilder: (current, previous) => Stack(alignment: alignment, fit: StackFit.passthrough, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: animation.drive(Tween(begin: const Offset(0, .015), end: Offset.zero)),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(state), child: child),
    );
  }
}

/// Marks when a list appeared, for its [Entrance] rows.
class EntranceGroup extends StatefulWidget {
  const EntranceGroup({super.key, this.resetOn, required this.child});

  /// When this changes (the feed arrived, another source), the rows rise in again.
  final Object? resetOn;
  final Widget child;

  @override
  State<EntranceGroup> createState() => _EntranceGroupState();
}

class _EntranceGroupState extends State<EntranceGroup> {
  var _shownAt = DateTime.now();

  @override
  void didUpdateWidget(EntranceGroup old) {
    super.didUpdateWidget(old);
    if (old.resetOn != widget.resetOn) _shownAt = DateTime.now();
  }

  @override
  Widget build(BuildContext context) => _EntranceScope(shownAt: _shownAt, child: widget.child);
}

class _EntranceScope extends InheritedWidget {
  const _EntranceScope({required this.shownAt, required super.child});
  final DateTime shownAt;

  @override
  bool updateShouldNotify(_EntranceScope old) => old.shownAt != shownAt;
}

/// One row of a list: rises and fades in [index] × 45 ms after the list appeared.
class Entrance extends StatelessWidget {
  const Entrance({super.key, required this.index, required this.child});

  /// Rows past this just show (they start below the fold).
  static const maxAnimated = 10;

  /// Rows built after this (scrolled into view) just show.
  static const window = Duration(milliseconds: 700);

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_EntranceScope>();
    if (scope == null || index >= maxAnimated || VibraMotion.reduced(context) || DateTime.now().difference(scope.shownAt) > window) {
      return child;
    }
    final delay = VibraMotion.stagger * index;
    final total = VibraMotion.slow + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(delay.inMilliseconds / total.inMilliseconds, 1, curve: VibraMotion.enter),
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}
