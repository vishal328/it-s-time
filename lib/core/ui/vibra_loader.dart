// Vibra loaders for Flutter. No packages, one AnimationController each, stops when off screen
// (TickerMode) and shows a still frame when the OS asks for reduced motion.
//
//   VibraLoader()                     brand mark: the "v." dot bounces and lands with a ripple
//   VibraLoader(onBrand: true)        white version for the gradient splash / welcome screen
//   VibraDots()                       three-dot wave for buttons, chat "loading more", list footers
//   VibraLoadingScreen()              full screen: gradient + white loader (cold start, blocking work)
//
// Logo is concept 1 ("v." spark). If another concept is picked, only _VPainter changes.
import 'dart:math' as math;

import 'package:flutter/material.dart';

const _violet = Color(0xFF895CF6), _lilac = Color(0xFFB57BF7), _pink = Color(0xFFF472B6);
const vibraGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [_violet, _lilac, _pink],
  stops: [0, .55, 1],
);

bool _still(BuildContext c) => MediaQuery.maybeDisableAnimationsOf(c) ?? false;

class VibraLoader extends StatefulWidget {
  const VibraLoader({super.key, this.size = 56, this.onBrand = false, this.semanticLabel = 'Loading'});
  final double size;
  final bool onBrand;
  final String semanticLabel;
  @override
  State<VibraLoader> createState() => _VibraLoaderState();
}

class _VibraLoaderState extends State<VibraLoader> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = _still(context);
    return Semantics(
      label: widget.semanticLabel,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(painter: _VPainter(still ? const AlwaysStoppedAnimation(.1) : _c, widget.onBrand)),
        ),
      ),
    );
  }
}

class _VPainter extends CustomPainter {
  _VPainter(this.t, this.onBrand) : super(repaint: t);
  final Animation<double> t;
  final bool onBrand;

  // Keyframes match the admin CSS: land/squash at 0, rise to 45%, fall to 80%, squash at 90%.
  static double _lift(double p) {
    if (p < .10) return 0;
    if (p < .45) return Curves.easeOut.transform((p - .10) / .35);
    if (p < .80) return 1 - Curves.easeIn.transform((p - .45) / .35);
    return 0;
  }

  static Offset _squash(double p) {
    double s(double x) => math.sin(x * math.pi);
    if (p >= .80 && p < 1) return Offset(1 + .15 * s((p - .80) / .20), 1 - .15 * s((p - .80) / .20));
    if (p >= .10 && p < .80) return const Offset(.95, 1.05);
    return const Offset(1, 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Artwork lives in a 1024 box; mark spans x 218..828, y 298..716. Fit that with headroom for the bounce.
    final k = size.width / 680;
    canvas.save();
    canvas.translate(size.width / 2 - 523 * k, size.height / 2 - 470 * k);
    canvas.scale(k);
    final p = t.value;
    final bounds = const Rect.fromLTWH(218, 298, 610, 418);
    final vPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 148
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (onBrand) {
      vPaint.color = Colors.white;
    } else {
      vPaint.shader = vibraGradient.createShader(bounds);
    }
    canvas.drawPath(
      Path()
        ..moveTo(292, 372)
        ..lineTo(452, 676)
        ..lineTo(612, 372),
      vPaint,
    );

    final dotColor = onBrand ? Colors.white : _pink;
    // ripple on landing
    final rp = p < .35 ? p / .35 : (p > .9 ? 0.0 : -1.0);
    if (rp >= 0) {
      canvas.drawCircle(
        const Offset(752, 640),
        76 + 110 * rp,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14 * (1 - rp)
          ..color = dotColor.withValues(alpha: .5 * (1 - rp)),
      );
    }
    final sq = _squash(p);
    canvas.save();
    canvas.translate(752, 716 - 230 * _lift(p));
    canvas.scale(sq.dx, sq.dy);
    canvas.drawCircle(const Offset(0, -76), 76, Paint()..color = dotColor);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VPainter old) => old.onBrand != onBrand || old.t != t;
}

class VibraDots extends StatefulWidget {
  const VibraDots({super.key, this.dotSize = 8, this.color});
  final double dotSize;
  final Color? color; // null = brand violet, lilac, pink
  @override
  State<VibraDots> createState() => _VibraDotsState();
}

class _VibraDotsState extends State<VibraDots> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = _still(context);
    const cols = [_violet, _lilac, _pink];
    return Semantics(
      label: 'Loading',
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final ph = still ? 0.0 : ((_c.value - i * .16) % 1.0);
              final w = ph < .5 ? math.sin(ph * 2 * math.pi) : 0.0; // up and back, then rest
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: widget.dotSize * .3),
                child: Transform.translate(
                  offset: Offset(0, -widget.dotSize * .6 * w),
                  child: Opacity(
                    opacity: .55 + .45 * w,
                    child: Container(
                      width: widget.dotSize,
                      height: widget.dotSize,
                      decoration: BoxDecoration(color: widget.color ?? cols[i], shape: BoxShape.circle),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class VibraLoadingScreen extends StatelessWidget {
  const VibraLoadingScreen({super.key, this.message});
  final String? message;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: vibraGradient),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const VibraLoader(size: 96, onBrand: true),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ],
        ],
      ),
    ),
  );
}
