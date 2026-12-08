// Bottom navigation: a floating dock above the bottom inset. The selected tab is a brand-gradient pill
// with its name beside the icon; the others are duotone icons. Counts sit in small pink badges.
//
// Smoothness: one animation drives everything. Changing tab animates a single "position" (a fractional
// tab index) from where the pill is now to the new tab, and every frame derives the slot widths, the
// pill's place and size, the label fades and the icon colours from that one value. The pill is one
// shape that glides and stretches (no per-tab containers growing and shrinking out of step), a tap in
// the middle of a move carries on from where the pill is, and the dock repaints on its own layer. It
// holds still under "reduce motion". Each tab keeps its name for screen readers and as its tooltip.
//
// On iPhone the dock is Liquid Glass (the page shows through, blurred). Sliding a finger along the dock
// drags the pill with it, ticking at each tab, and letting go settles on the nearest tab (as the iOS 26
// tab bar does).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'liquid_glass.dart';

class VibraTab {
  const VibraTab({required this.label, required this.icon, this.badge});

  /// Shown in the selected pill; read out by screen readers and used as the tooltip.
  final String label;

  /// Usually VIcon(..., size: 23); the profile tab passes the user's avatar.
  final Widget icon;
  final int? badge;
}

class VibraTabBar extends StatefulWidget {
  const VibraTabBar({super.key, required this.tabs, required this.currentIndex, required this.onTap});
  final List<VibraTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;

  static const pillHeight = 64.0;
  static const _motion = Duration(milliseconds: 460);

  @override
  State<VibraTabBar> createState() => _VibraTabBarState();
}

class _VibraTabBarState extends State<VibraTabBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: VibraTabBar._motion, value: 1);

  // A smooth glide that settles gently (no bounce, so the pill never overshoots its slot).
  static const _curve = Cubic(.22, 1, .36, 1);
  late double _from = widget.currentIndex.toDouble();
  late double _to = widget.currentIndex.toDouble();

  /// The pill's position while a finger drags it along the dock (null otherwise).
  final _drag = ValueNotifier<double?>(null);
  double _dockWidth = 1;

  double get _pos => _drag.value ?? _from + (_to - _from) * _curve.transform(_c.value);

  /// The tab position under the finger (the dock has 7 px of padding round the tabs).
  double _under(Offset local) {
    final n = widget.tabs.length;
    var x = local.dx - 7;
    if (Directionality.of(context) == TextDirection.rtl) x = _dockWidth - x;
    return (x / (_dockWidth / n) - .5).clamp(0.0, n - 1.0);
  }

  void _dragStart(DragStartDetails d) {
    _c.stop();
    _drag.value = _under(d.localPosition);
  }

  void _dragUpdate(DragUpdateDetails d) {
    final v = _drag.value;
    if (v == null) return;
    // The pill sits under the finger, as the iOS 26 tab bar's lens does; a tick at each tab.
    final next = _under(d.localPosition);
    if (next.round() != v.round()) HapticFeedback.selectionClick();
    _drag.value = next;
  }

  void _dragEnd([DragEndDetails? _]) {
    final v = _drag.value;
    if (v == null) return;
    final target = v.round();
    _drag.value = null;
    _from = v;
    _to = target.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
    if (target != widget.currentIndex) widget.onTap(target);
  }

  @override
  void didUpdateWidget(VibraTabBar old) {
    super.didUpdateWidget(old);
    if (widget.currentIndex.toDouble() == _to) return;
    // Start from wherever the pill is right now, even mid-move.
    _from = _pos;
    _to = widget.currentIndex.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _drag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      // Floats above the system gesture/home area.
      padding: EdgeInsets.fromLTRB(16, 6, 16, bottom + 10),
      child: GestureDetector(
        onHorizontalDragStart: _dragStart,
        onHorizontalDragUpdate: _dragUpdate,
        onHorizontalDragEnd: _dragEnd,
        onHorizontalDragCancel: _dragEnd,
        child: SizedBox(
          height: VibraTabBar.pillHeight,
          child: LiquidGlass(
            borderRadius: BorderRadius.circular(26),
            padding: const EdgeInsets.all(7),
            tint: .5,
            shadows: [
              BoxShadow(
                color: c.shadow.withValues(alpha: c.shadow.a * 2.2),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
            fallback: BoxDecoration(
              color: c.card.withValues(alpha: .97),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: c.line.withValues(alpha: .7)),
              boxShadow: [
                BoxShadow(
                  color: c.shadow.withValues(alpha: c.shadow.a * 2.2),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: RepaintBoundary(
              child: LayoutBuilder(
                builder: (context, box) {
                  _dockWidth = box.maxWidth;
                  return AnimatedBuilder(animation: Listenable.merge([_c, _drag]), builder: (context, _) => _dock(context, box.maxWidth));
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dock(BuildContext context, double width) {
    final c = context.colors;
    final tabs = widget.tabs;
    final n = tabs.length;
    final pos = _pos.clamp(0.0, (n - 1).toDouble());

    // How "selected" each tab is right now, 0..1; the two around the pill always add up to 1, so the
    // slots always fill the dock exactly.
    final k = [for (var i = 0; i < n; i++) (1 - (pos - i).abs()).clamp(0.0, 1.0)];
    final wide = n <= 1 ? width : width * (n >= 4 ? .38 : .46);
    final narrow = n <= 1 ? 0.0 : (width - wide) / (n - 1);
    final widths = [for (var i = 0; i < n; i++) narrow + (wide - narrow) * k[i]];
    final lefts = <double>[];
    var x = 0.0;
    for (final w in widths) {
      lefts.add(x);
      x += w;
    }
    final a = pos.floor(), b = math.min(a + 1, n - 1), f = pos - a;
    final pillLeft = lefts[a] + (lefts[b] - lefts[a]) * f;
    final pillWidth = widths[a] + (widths[b] - widths[a]) * f;

    // The new icon swells a touch and settles while the pill arrives.
    final bump = _drag.value != null ? 0.0 : math.sin(math.pi * _c.value) * .14;

    return Stack(
      children: [
        Positioned(
          left: pillLeft + 2,
          width: math.max(0, pillWidth - 4),
          top: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.circular(19),
              boxShadow: [BoxShadow(color: c.primary.withValues(alpha: .35), blurRadius: 14, offset: const Offset(0, 5))],
            ),
          ),
        ),
        Row(
          children: [
            for (var i = 0; i < n; i++)
              SizedBox(
                width: widths[i],
                child: _TabButton(
                  tab: tabs[i],
                  selected: i == widget.currentIndex,
                  amount: k[i],
                  scale: i == _to ? 1 + bump : 1,
                  onTap: () {
                    if (i != widget.currentIndex) HapticFeedback.selectionClick();
                    widget.onTap(i);
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.tab, required this.selected, required this.amount, required this.scale, required this.onTap});
  final VibraTab tab;
  final bool selected;

  /// 0: plain icon; 1: on the pill with its name showing.
  final double amount;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = Color.lerp(c.navInactive, c.onPrimary, amount)!;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: Tooltip(
        message: tab.label,
        excludeFromSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ClipRect(
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Transform.scale(
                        scale: scale,
                        child: IconTheme(
                          data: IconThemeData(color: color, size: 23),
                          child: tab.icon,
                        ),
                      ),
                      if (tab.badge != null && tab.badge! > 0)
                        Positioned(
                          top: -6,
                          right: -9,
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(tab.badge),
                            tween: Tween(begin: .4, end: 1),
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.elasticOut,
                            builder: (_, s, child) => Transform.scale(scale: s, child: child),
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 18),
                              height: 18,
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.pink,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: Color.lerp(c.card, c.onPrimary, amount)!, width: 2),
                              ),
                              child: Text(tab.badge! > 99 ? '99+' : '${tab.badge}', style: VibraType.badge.copyWith(color: c.onPrimary)),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // The name fades and slides in beside the icon as the pill arrives; it is only built
                  // while it shows, and its width follows the slot (no separate size animation).
                  if (amount > .02)
                    Flexible(
                      child: Padding(
                        // A count badge sits over the icon's top-right corner: the name keeps clear of it.
                        padding: EdgeInsets.only(left: (tab.badge != null && tab.badge! > 0 ? 18 : 8) * amount),
                        child: Opacity(
                          opacity: Curves.easeIn.transform(amount),
                          child: Transform.translate(
                            offset: Offset(8 * (1 - amount), 0),
                            child: Text(
                              tab.label,
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              softWrap: false,
                              style: VibraType.label.copyWith(color: c.onPrimary),
                            ),
                          ),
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
