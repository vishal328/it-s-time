// Pages whose content runs up under the status bar (a profile's coloured header sits behind the clock)
// would otherwise scroll their text under the clock and icons. Once the page has scrolled past
// [showAfter] (the header gone), a band in the page background fades in behind the status bar, with a
// hairline under it, so the clock always sits on a clean surface.
//
// [header]: the page's coloured header (its decoration and its height down to where its rounded
// corners start). It is painted behind the page too, growing as the page is pulled down past its top
// (iPhone's bounce, pull to refresh), so the gap above the header shows its colours, not a blank band.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class StatusBarScrim extends StatefulWidget {
  const StatusBarScrim({super.key, required this.child, this.showAfter = 0, this.header});
  final Widget child;
  final ({Decoration decoration, double height})? header;

  /// How far the page scrolls before the band shows (e.g. the header's height).
  final double showAfter;

  @override
  State<StatusBarScrim> createState() => _StatusBarScrimState();
}

class _StatusBarScrimState extends State<StatusBarScrim> {
  final _shown = ValueNotifier(false);
  final _pixels = ValueNotifier(0.0);

  @override
  void dispose() {
    _shown.dispose();
    _pixels.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      _shown.value = n.metrics.pixels > widget.showAfter;
      _pixels.value = n.metrics.pixels;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = MediaQuery.paddingOf(context).top;
    final header = widget.header;
    return Stack(
      children: [
        if (header != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<double>(
              valueListenable: _pixels,
              builder: (_, px, _) => SizedBox(
                key: const Key('header-backdrop'),
                height: (header.height - px).clamp(0.0, double.infinity),
                child: DecoratedBox(decoration: header.decoration),
              ),
            ),
          ),
        NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top,
          child: IgnorePointer(
            child: ValueListenableBuilder<bool>(
              valueListenable: _shown,
              builder: (_, shown, _) => AnimatedOpacity(
                key: const Key('status-bar-scrim'),
                opacity: shown ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.bg,
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
