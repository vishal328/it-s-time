import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/home_screen/bento/bento_tile.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Second hand and centre dot.
const _clockRed = Color(0xFFDC2626);

/// Analog clock over the digital time; no tap target. Ticks once a second
/// on the second (steps, not smooth). With reduced motion the colon stops
/// blinking; the second hand still moves (it's information).
class ClockTile extends StatefulWidget {
  const ClockTile({super.key});

  @override
  State<ClockTile> createState() => _ClockTileState();
}

class _ClockTileState extends State<ClockTile> {
  late DateTime _now = AppUtils.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  /// Next tick on the next whole second.
  void _schedule() {
    final now = AppUtils.now();
    final wait = Duration(milliseconds: 1000 - now.millisecond);
    _timer = Timer(wait, () {
      if (!mounted) return;
      setState(() => _now = AppUtils.now());
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final time = LocaleFormats.time(context, _now);
    final still = MediaQuery.disableAnimationsOf(context);
    final colonOn = still || _now.second.isEven;
    final parts = time.digits.split(':');
    final digitStyle = ts(24, FontWeight.w800, t.text, letterSpacing: -2);
    final periodStyle = ts(8, FontWeight.w700, t.text);

    Widget digits = Text.rich(
      TextSpan(
        style: digitStyle,
        children: [
          TextSpan(text: parts.first),
          if (parts.length > 1) ...[
            TextSpan(
              text: ':',
              style: TextStyle(
                color: colonOn ? t.text : t.text.withValues(alpha: 0),
              ),
            ),
            TextSpan(text: parts.sublist(1).join(':')),
          ],
        ],
      ),
    );

    return BentoTile(
      minHeight: bentoSmallHeight,
      padding: const EdgeInsets.all(12),
      semanticLabel: time.text,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 84,
            child: CustomPaint(
              painter: AnalogClockPainter(
                time: _now,
                face: t.surface2,
                border: t.border,
                hands: t.text,
              ),
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                if (time.period != null && time.periodFirst) ...[
                  Text(time.period!, style: periodStyle),
                  const SizedBox(width: 6),
                ],
                digits,
                if (time.trailing != null) ...[
                  const SizedBox(width: 6),
                  Text(time.trailing!, style: periodStyle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The 84 px face, drawn in a 100 × 100 box: face r 46 with a 2 border,
/// 12 ticks (3/6/9/12 longer and bolder), hour and minute hands, red
/// second hand and centre dot.
class AnalogClockPainter extends CustomPainter {
  AnalogClockPainter({
    required this.time,
    required this.face,
    required this.border,
    required this.hands,
  });

  final DateTime time;
  final Color face;
  final Color border;
  final Color hands;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    const c = Offset(50, 50);
    canvas.drawCircle(c, 46, Paint()..color = face);
    canvas.drawCircle(
      c,
      46,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // A line along the 12 o'clock axis, from y [from] to y [to] (measured
    // from the top of the box), turned by [turns] of a full circle.
    void radial(double turns, double from, double to, Paint p) {
      canvas.save();
      canvas.translate(50, 50);
      canvas.rotate(turns * 2 * math.pi);
      canvas.drawLine(Offset(0, from - 50), Offset(0, to - 50), p);
      canvas.restore();
    }

    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 12; i++) {
      final major = i % 3 == 0;
      radial(
        i / 12,
        major ? 7 : 8,
        major ? 14 : 11,
        stroke(major ? hands : hands.withValues(alpha: 0.45), major ? 3 : 1.5),
      );
    }

    final h = time.hour % 12, m = time.minute, s = time.second;
    radial((h + m / 60) / 12, 50, 28, stroke(hands, 5));
    radial((m + s / 60) / 60, 50, 17, stroke(hands, 3.5));
    radial(s / 60, 60, 12, stroke(_clockRed, 1.6));

    canvas.drawCircle(c, 4, Paint()..color = _clockRed);
    canvas.drawCircle(c, 1.6, Paint()..color = face);
    canvas.restore();
  }

  @override
  bool shouldRepaint(AnalogClockPainter old) =>
      old.time != time ||
      old.face != face ||
      old.border != border ||
      old.hands != hands;
}
