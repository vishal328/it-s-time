import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/export/app_utils_exports.dart';

/// The time picker card's wheels: hours, ":", minutes and (on a 12 h
/// clock) AM/PM, over a tint selection band.
class TimeWheel extends StatelessWidget {
  const TimeWheel({
    super.key,
    required this.hour,
    required this.minute,
    required this.use24h,
    required this.am,
    required this.pm,
    this.periodFirst = false,
    required this.onChanged,
  });

  /// 0–23.
  final int hour;
  final int minute;
  final bool use24h;
  final String am;
  final String pm;

  /// Japanese: 午前/午後 before the hours.
  final bool periodFirst;
  final void Function(int hour, int minute) onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isPm = hour >= 12;
    final h12 = hour % 12 == 0 ? 12 : hour % 12;

    final hours = Wheel(
      key: const ValueKey('hours'),
      count: use24h ? 24 : 12,
      index: use24h ? hour : h12 - 1,
      looping: true,
      width: 64,
      label: (i) => use24h ? i.toString().padLeft(2, '0') : '${i + 1}',
      onChanged: (i) =>
          onChanged(use24h ? i : ((i + 1) % 12) + (isPm ? 12 : 0), minute),
    );
    final minutes = Wheel(
      key: const ValueKey('minutes'),
      count: 60,
      index: minute,
      looping: true,
      width: 64,
      label: (i) => i.toString().padLeft(2, '0'),
      onChanged: (i) => onChanged(hour, i),
    );
    final period = use24h
        ? null
        : Wheel(
            key: const ValueKey('period'),
            count: 2,
            index: isPm ? 1 : 0,
            looping: false,
            width: 72,
            selectedSize: 26,
            otherSize: 20,
            label: (i) => i == 0 ? am : pm,
            onChanged: (i) => onChanged(hour % 12 + (i == 1 ? 12 : 0), minute),
          );

    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          left: 14,
          right: 14,
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              color: t.tint,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 16,
          children: [
            if (period != null && periodFirst) period,
            hours,
            ExcludeSemantics(
              child: Text(
                ':',
                style: ts(38, FontWeight.w800, t.text, height: 1),
              ),
            ),
            minutes,
            if (period != null && !periodFirst) period,
          ],
        ),
      ],
    );
  }
}

/// One wheel: the selected row is 54 high with 42/800 text, the others 36
/// high with 24/500 faint text, sizes easing between as it turns. Drag or
/// fling to turn; it settles on a row and ticks (haptic) on every step.
class Wheel extends StatefulWidget {
  const Wheel({
    super.key,
    required this.count,
    required this.index,
    required this.looping,
    required this.width,
    required this.label,
    required this.onChanged,
    this.selectedSize = 42,
    this.otherSize = 24,
  });

  final int count;
  final int index;
  final bool looping;
  final double width;
  final String Function(int) label;
  final ValueChanged<int> onChanged;
  final double selectedSize;
  final double otherSize;

  static const selectedRow = 54.0;
  static const otherRow = 36.0;

  /// Two full rows and half a row each side of the selected one.
  static const height = selectedRow + otherRow * 3;

  @override
  State<Wheel> createState() => WheelState();
}

class WheelState extends State<Wheel> with SingleTickerProviderStateMixin {
  late double _pos = widget.index.toDouble();
  late final AnimationController _anim = AnimationController.unbounded(
    vsync: this,
  )..addListener(() => _moveTo(_anim.value));
  int _lastTick = 0;

  /// Distance between row centres next to the selected row.
  static const _step = (Wheel.selectedRow + Wheel.otherRow) / 2;

  @override
  void initState() {
    super.initState();
    _lastTick = widget.index;
  }

  @override
  void didUpdateWidget(Wheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_anim.isAnimating || _dragging) return;
    if (_wrap(_pos.round()) != widget.index) {
      // Changed from outside (e.g. the AM/PM wheel): jump there.
      _pos = widget.index.toDouble();
      _lastTick = widget.index;
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  bool _dragging = false;

  int _wrap(int i) => widget.looping
      ? ((i % widget.count) + widget.count) % widget.count
      : i.clamp(0, widget.count - 1);

  double _clamp(double p) =>
      widget.looping ? p : p.clamp(0.0, (widget.count - 1).toDouble());

  void _moveTo(double p) {
    setState(() => _pos = _clamp(p));
    final i = _wrap(_pos.round());
    if (i != _lastTick) {
      _lastTick = i;
      HapticFeedback.selectionClick();
      widget.onChanged(i);
    }
  }

  void _settle(double velocityRows) {
    final target = _clamp((_pos + velocityRows * 0.35).roundToDouble());
    _anim
      ..value = _pos
      ..animateWith(
        ScrollSpringSimulation(
          SpringDescription.withDampingRatio(mass: 1, stiffness: 120),
          _pos,
          target,
          velocityRows,
        ),
      );
  }

  /// Turns [by] rows at once (screen reader, taps on other rows).
  void step(int by) {
    _anim.stop();
    _moveTo((_pos.round() + by).toDouble());
  }

  /// Offset of a row [d] rows from the selected one.
  static double _offset(double d) {
    final a = d.abs();
    final y = a <= 1 ? a * _step : _step + (a - 1) * Wheel.otherRow;
    return d.sign * y;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final current = _wrap(_pos.round());
    final first = (_pos - 3).floor();
    final last = (_pos + 3).ceil();
    final rows = <Widget>[];
    for (var i = first; i <= last; i++) {
      if (!widget.looping && (i < 0 || i >= widget.count)) continue;
      final d = i - _pos;
      if (d.abs() > 2.6) continue;
      final k = (1 - d.abs()).clamp(0.0, 1.0);
      final size =
          widget.otherSize + (widget.selectedSize - widget.otherSize) * k;
      final color = Color.lerp(t.faint, t.text, k)!;
      final weight = k > 0.5 ? FontWeight.w800 : FontWeight.w500;
      // Rows past the first neighbour fade out before the edge, so no
      // half-cut numbers show.
      final fade = (1.8 - d.abs()).clamp(0.0, 0.8) / 0.8;
      rows.add(
        Positioned(
          left: 0,
          right: 0,
          top: Wheel.height / 2 + _offset(d) - Wheel.selectedRow / 2,
          height: Wheel.selectedRow,
          child: Opacity(
            opacity: fade,
            child: Center(
              child: Text(
                widget.label(_wrap(i)),
                maxLines: 1,
                style: ts(size, weight, color, height: 1),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      value: widget.label(current),
      increasedValue: widget.label(_wrap(current + 1)),
      decreasedValue: widget.label(_wrap(current - 1)),
      onIncrease: () => step(1),
      onDecrease: () => step(-1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) {
          _anim.stop();
          _dragging = true;
        },
        onVerticalDragUpdate: (e) => _moveTo(_pos - e.delta.dy / _step),
        onVerticalDragEnd: (e) {
          _dragging = false;
          final v = -(e.primaryVelocity ?? 0) / _step;
          if (reduce) {
            _moveTo(_clamp(_pos.roundToDouble()));
          } else {
            _settle(v.clamp(-30, 30));
          }
        },
        onTapUp: (e) {
          // Tap a row above or below to step to it.
          final dy = e.localPosition.dy - Wheel.height / 2;
          if (dy.abs() < Wheel.selectedRow / 2) return;
          final away = 1 + ((dy.abs() - _step) / Wheel.otherRow).round();
          step(dy.sign.toInt() * away.clamp(1, 2));
        },
        child: SizedBox(
          width: widget.width,
          height: Wheel.height,
          child: ClipRect(child: Stack(children: rows)),
        ),
      ),
    );
  }
}
