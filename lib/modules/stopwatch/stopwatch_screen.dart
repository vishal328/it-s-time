import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/stopwatch/stopwatch_controller.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Design "Stopwatch" and "StopwatchRunning": time inside a gradient ring,
/// two buttons, then the tip card or the laps card.
class StopwatchScreen extends ConsumerStatefulWidget {
  const StopwatchScreen({super.key});

  @override
  ConsumerState<StopwatchScreen> createState() => _StopwatchScreenState();
}

class _StopwatchScreenState extends ConsumerState<StopwatchScreen> {
  void _press(void Function(StopwatchController c) action) {
    HapticFeedback.lightImpact();
    action(ref.read(stopwatchProvider.notifier));
  }

  /// Rebuilds only when the stopwatch changes (start, lap, reset...); the
  /// running time is redrawn by [_LiveRing] alone, every frame.
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final sw = ref.watch(stopwatchProvider);
    final laps = sw.laps;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.stopwatch,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  20 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  children: [
                    const _LiveRing(),
                    const SizedBox(height: 22),
                    _Buttons(state: sw, onPress: _press),
                    const SizedBox(height: 22),
                    if (laps.isEmpty)
                      const _TipCard()
                    else
                      Flexible(child: _LapsCard(laps: laps)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The ring and time; ticks every frame while running.
class _LiveRing extends ConsumerStatefulWidget {
  const _LiveRing();

  @override
  ConsumerState<_LiveRing> createState() => _LiveRingState();
}

class _LiveRingState extends ConsumerState<_LiveRing>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    if (ref.read(stopwatchProvider).running) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(stopwatchProvider.select((s) => s.running), (_, running) {
      if (running && !_ticker.isActive) _ticker.start();
      if (!running && _ticker.isActive) _ticker.stop();
    });
    final sw = ref.watch(stopwatchProvider);
    final now = AppUtils.now();
    final elapsed = sw.elapsed(now);
    return RepaintBoundary(
      child: _Ring(
        elapsed: elapsed,
        subtitle: sw.atZero
            ? l10n.readyWhenYouAre
            : l10n.lapCurrent(
                sw.currentLapNumber,
                formatStopwatch(sw.currentLap(now)),
              ),
        semanticLabel: sw.atZero
            ? l10n.stopwatchAtZero
            : (sw.running
                  ? l10n.stopwatchRunningLabel
                  : l10n.stopwatchPausedLabel)(_spoken(l10n, elapsed)),
      ),
    );
  }

  /// "1 minute 24 seconds" for screen readers.
  static String _spoken(AppLocalizations l10n, Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    return [
      if (h > 0) l10n.hoursCount(h),
      if (h > 0 || m > 0) l10n.minutesCount(m),
      l10n.secondsCount(s),
    ].join(' ');
  }
}

/// Ring 280, radius 124, stroke 16, with the time and subtitle centred.
class _Ring extends StatelessWidget {
  const _Ring({
    required this.elapsed,
    required this.subtitle,
    required this.semanticLabel,
  });

  final Duration elapsed;
  final String subtitle;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final progress =
        (elapsed.inMicroseconds % Duration.microsecondsPerMinute) /
        Duration.microsecondsPerMinute;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 280,
        child: CustomPaint(
          painter: _RingPainter(
            progress: progress,
            fill: t.surface,
            track: t.surface2,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatStopwatch(elapsed),
                  style: ts(
                    46,
                    FontWeight.w800,
                    t.text,
                  ).copyWith(fontFeatures: _tabular),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: ts(
                    14,
                    FontWeight.w600,
                    t.muted,
                  ).copyWith(fontFeatures: _tabular),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.fill,
    required this.track,
  });

  /// Seconds within the current minute ÷ 60.
  final double progress;
  final Color fill;
  final Color track;

  static const radius = 124.0;
  static const stroke = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas
      ..drawCircle(c, radius, Paint()..color = fill)
      ..drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = track,
      );
    if (progress <= 0) return;
    final rect = Rect.fromCircle(center: c, radius: radius);
    // Gradient over the ring's box, sky top-left to primary bottom-right.
    final box = rect.inflate(stroke / 2);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accentSky, AppColors.primary],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.fill != fill || old.track != track;
}

/// Ready: Reset (disabled) + Start. Running: Lap + Pause. Paused: Reset +
/// Resume.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.state, required this.onPress});

  final StopwatchState state;
  final void Function(void Function(StopwatchController c)) onPress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const pad = EdgeInsets.symmetric(horizontal: 18);
    final Widget left;
    final Widget right;
    if (state.running) {
      left = AppButton.secondary(
        label: l10n.lap,
        leadingIcon: 'flag',
        padding: pad,
        onTap: () => onPress((c) => c.lap()),
      );
      right = AppButton.primary(
        label: l10n.pause,
        leadingIcon: 'pause',
        padding: pad,
        onTap: () => onPress((c) => c.pause()),
      );
    } else if (state.atZero) {
      left = AppButton.disabled(
        label: l10n.reset,
        leadingIcon: 'reset',
        padding: pad,
      );
      right = AppButton.primary(
        label: l10n.start,
        leadingIcon: 'play',
        padding: pad,
        onTap: () => onPress((c) => c.start()),
      );
    } else {
      left = AppButton.secondary(
        label: l10n.reset,
        leadingIcon: 'reset',
        padding: pad,
        onTap: () => onPress((c) => c.reset()),
      );
      right = AppButton.primary(
        label: l10n.resume,
        leadingIcon: 'play',
        padding: pad,
        onTap: () => onPress((c) => c.resume()),
      );
    }
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    );
  }
}

/// Ready (and running before the first lap): flag tile and the hint.
class _TipCard extends StatelessWidget {
  const _TipCard();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const IconTile(icon: 'flag', size: 40, radius: 13),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.stopwatchTip,
              style: ts(14, FontWeight.w400, t.muted, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Laps newest first, fastest and slowest marked; scrolls inside the space
/// left.
class _LapsCard extends StatelessWidget {
  const _LapsCard({required this.laps});

  final List<Lap> laps;

  @override
  Widget build(BuildContext context) {
    final marks = fastestSlowest(laps);
    return AppCard(
      clip: true,
      child: ListView.separated(
        shrinkWrap: laps.length < 12,
        padding: const EdgeInsets.symmetric(vertical: 2),
        itemCount: laps.length,
        separatorBuilder: (_, _) => const AppDivider(),
        itemBuilder: (context, i) {
          final l = laps[i];
          return _LapRow(
            lap: l,
            mark: l.number == marks.fastest
                ? _Mark.fastest
                : l.number == marks.slowest
                ? _Mark.slowest
                : null,
          );
        },
      ),
    );
  }
}

enum _Mark { fastest, slowest }

/// Padding 12 16: "Lap n" (+ badge), lap time (86), total (76, right).
class _LapRow extends StatelessWidget {
  const _LapRow({required this.lap, this.mark});

  final Lap lap;
  final _Mark? mark;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final color = switch (mark) {
      _Mark.fastest => t.tintText,
      _Mark.slowest => t.danger,
      null => t.text,
    };
    TextStyle style(Color c, [FontWeight w = FontWeight.w700]) =>
        ts(15, w, c).copyWith(fontFeatures: _tabular);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    l10n.lapN(lap.number),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style(color),
                  ),
                ),
                if (mark != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 2,
                      horizontal: 7,
                    ),
                    decoration: BoxDecoration(
                      color: mark == _Mark.fastest ? t.tint : t.dangerTint,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      mark == _Mark.fastest ? l10n.fastest : l10n.slowest,
                      style: ts(11, FontWeight.w800, color),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            width: 86,
            child: Text(formatStopwatch(lap.lap), style: style(color)),
          ),
          SizedBox(
            width: 76,
            child: Text(
              formatStopwatch(lap.total),
              textAlign: TextAlign.right,
              style: style(t.muted, FontWeight.w400),
            ),
          ),
        ],
      ),
    );
  }
}
