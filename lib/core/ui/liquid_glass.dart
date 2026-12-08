// "Liquid Glass" surfaces on iPhone (iOS 26's material): what is behind shows through, blurred and a
// little more saturated, under a thin tint, with a bright rim of light on the edge and a soft sheen at
// the top. Used by the tab dock, bottom sheets and round header buttons. Other platforms keep the solid
// card look ([fallback]), so Android is unchanged.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// iPhone, iPad and Mac: where the app follows Apple's look (glass, swipe back from anywhere).
/// Reads the theme's platform, so tests can switch it.
bool isApple(BuildContext context) {
  final p = Theme.of(context).platform;
  return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
}

class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    required this.fallback,
    this.borderRadius = BorderRadius.zero,
    this.circle = false,
    this.blur = 20,
    this.tint = .62,
    this.shadows = const [],
    this.padding,
  });

  final Widget child;

  /// The solid look used off Apple platforms.
  final BoxDecoration fallback;
  final BorderRadius borderRadius;
  final bool circle;
  final double blur;

  /// How opaque the card-coloured tint is (0 clear glass, 1 solid).
  final double tint;
  final List<BoxShadow> shadows;
  final EdgeInsetsGeometry? padding;

  /// Saturation 1.5: colours behind the glass glow a little instead of turning grey.
  static const _saturate = ColorFilter.matrix(<double>[
    1.3935, -.3575, -.036, 0, 0, //
    -.1065, 1.1425, -.036, 0, 0, //
    -.1065, -.3575, 1.464, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    if (!isApple(context)) return Container(padding: padding, decoration: fallback, child: child);
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final shape = circle ? BoxShape.circle : BoxShape.rectangle;
    final radius = circle ? null : borderRadius;
    final content = BackdropFilter(
      filter: ImageFilter.compose(
        outer: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        inner: _saturate,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: shape,
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              c.card.withValues(alpha: tint + .1),
              c.card.withValues(alpha: tint - .08),
            ],
          ),
        ),
        // The sheen goes under the content (so text keeps full contrast), the thin rim over it.
        child: CustomPaint(
          painter: _GlassRim(circle: circle, radius: borderRadius, light: c.onPrimary, strength: dark ? .45 : 1, sheen: true),
          foregroundPainter: _GlassRim(circle: circle, radius: borderRadius, light: c.onPrimary, strength: dark ? .45 : 1, sheen: false),
          child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(shape: shape, borderRadius: radius, boxShadow: shadows),
      child: RepaintBoundary(
        child: circle ? ClipOval(child: content) : ClipRRect(borderRadius: borderRadius, child: content),
      ),
    );
  }
}

/// The rim of light and the top sheen that make a flat blur read as glass.
class _GlassRim extends CustomPainter {
  _GlassRim({required this.circle, required this.radius, required this.light, required this.strength, required this.sheen});

  /// True: paints the top sheen (under the content); false: the rim (over it).
  final bool sheen;
  final bool circle;
  final BorderRadius radius;
  final Color light;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = circle ? RRect.fromRectAndRadius(rect, Radius.circular(size.shortestSide / 2)) : radius.toRRect(rect);
    Color l(double a) => light.withValues(alpha: (a * strength).clamp(0, 1));

    if (sheen) {
      _paintSheen(canvas, size, rrect, l);
      return;
    }
    _paintRim(canvas, rect, rrect, l);
  }

  void _paintSheen(Canvas canvas, Size size, RRect rrect, Color Function(double) l) {
    // Light falling on the upper part of the glass.
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * .55),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [l(.32), l(0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * .55)),
    );
    canvas.restore();
  }

  void _paintRim(Canvas canvas, Rect rect, RRect rrect, Color Function(double) l) {
    // Rim: bright where the light hits (top left), fainter round the far side, a glint bottom right.
    canvas.drawRRect(
      rrect.deflate(.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [l(.95), l(.18), l(.12), l(.55)],
          stops: const [0, .4, .7, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassRim old) =>
      old.sheen != sheen || old.circle != circle || old.radius != radius || old.light != light || old.strength != strength;
}
