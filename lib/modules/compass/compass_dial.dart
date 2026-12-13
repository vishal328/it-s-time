import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:its_time/constant/constant.dart';
import 'package:its_time/utils/app_tokens.dart';

/// Compass dial, 300×300 (design "Compass"). The glow and the centre dot
/// stay put; the face, ticks, letters and needle turn by `-heading`.
///
/// [turns] is the unwrapped heading in turns (it keeps counting past one
/// turn), so the animation always takes the short way round 359° → 0°.
class CompassDial extends StatelessWidget {
  const CompassDial({
    super.key,
    required this.turns,
    required this.semanticLabel,
  });

  final double turns;
  final String semanticLabel;

  static const size = 300.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _GlowPainter(t))),
            Positioned.fill(
              child: AnimatedRotation(
                turns: -turns,
                duration: const Duration(milliseconds: 120),
                child: CustomPaint(painter: _CardPainter(t)),
              ),
            ),
            Positioned.fill(child: CustomPaint(painter: _DotPainter(t))),
          ],
        ),
      ),
    );
  }
}

/// Glow disc r 148 in the glow token.
class _GlowPainter extends CustomPainter {
  _GlowPainter(this.t);

  final AppTokens t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(size.center(Offset.zero), 148, Paint()..color = t.glow);
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.t != t;
}

/// Centre dot r 9, primary, 3 px surface stroke.
class _DotPainter extends CustomPainter {
  _DotPainter(this.t);

  final AppTokens t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas
      ..drawCircle(c, 9, Paint()..color = t.primary)
      ..drawCircle(
        c,
        9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = t.surface,
      );
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.t != t;
}

/// Face, ticks, N E S W and the needle, drawn with north up.
class _CardPainter extends CustomPainter {
  _CardPainter(this.t);

  final AppTokens t;

  static const north = Color(0xFFDC2626);

  @override
  void paint(Canvas canvas, Size size) {
    const c = Offset(150, 150);

    // Face r 140, surface with a 2 px border-colour stroke.
    canvas
      ..drawCircle(c, 140, Paint()..color = t.surface)
      ..drawCircle(
        c,
        140,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = t.border,
      );

    // Ticks every 5° from r 130 inwards: 16 × 2.5 every 30°, else 8 × 1.2
    // at 50%.
    for (var deg = 0; deg < 360; deg += 5) {
      final major = deg % 30 == 0;
      final a = deg * math.pi / 180;
      final dir = Offset(math.sin(a), -math.cos(a));
      final len = major ? 16.0 : 8.0;
      canvas.drawLine(
        c + dir * 130,
        c + dir * (130 - len),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = major ? 2.5 : 1.2
          ..color = major ? t.text : t.text.withValues(alpha: 0.5),
      );
    }

    // Letters at r 92, Open Sans 800 22, turned with their angle.
    const letters = ['N', 'E', 'S', 'W'];
    for (var i = 0; i < 4; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: letters[i],
          style: TextStyle(
            fontFamily: Constant.fontFamily,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1,
            color: i == 0 ? north : t.text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(i * math.pi / 2)
        ..translate(0, -92);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Needle: red north half, faint south half.
    canvas
      ..drawPath(
        Path()
          ..moveTo(150, 72)
          ..lineTo(161, 150)
          ..lineTo(139, 150)
          ..close(),
        Paint()..color = north,
      )
      ..drawPath(
        Path()
          ..moveTo(150, 228)
          ..lineTo(161, 150)
          ..lineTo(139, 150)
          ..close(),
        Paint()..color = t.faint,
      );
  }

  @override
  bool shouldRepaint(_CardPainter old) => old.t != t;
}

/// Fixed pointer above the dial: downward triangle 22 × 15, primary.
class CompassPointer extends StatelessWidget {
  const CompassPointer({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(22, 15),
    painter: _PointerPainter(context.tokens.primary),
  );
}

class _PointerPainter extends CustomPainter {
  _PointerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_PointerPainter old) => old.color != color;
}
