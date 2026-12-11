// Small celebrations for the app's two warm actions:
// - LikeHeart: when a like turns on, the heart squashes, springs up big and settles, a ring opens around
//   it and six dots fly out. Unliking just changes back, quietly.
// - WaveHand: the 👋 swings from the wrist (two or three swings), and keeps waving while [waving] is on
//   (the Hi button waves while the chat opens).
// Both hold still under "remove animations".
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_motion.dart';
import 'vibra_icons.dart';

class LikeHeart extends StatefulWidget {
  const LikeHeart({super.key, required this.liked, this.size = 18, required this.color, required this.likedColor});
  final bool liked;
  final double size;
  final Color color;
  final Color likedColor;

  @override
  State<LikeHeart> createState() => _LikeHeartState();
}

class _LikeHeartState extends State<LikeHeart> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));

  /// Squash a little, spring up past full size, settle.
  late final Animation<double> _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: .7).chain(CurveTween(curve: Curves.easeIn)), weight: 15),
    TweenSequenceItem(tween: Tween(begin: .7, end: 1.35).chain(CurveTween(curve: Curves.easeOut)), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0).chain(CurveTween(curve: VibraMotion.springBack)), weight: 55),
  ]).animate(_c);

  @override
  void didUpdateWidget(LikeHeart old) {
    super.didUpdateWidget(old);
    if (widget.liked && !old.liked && !VibraMotion.reduced(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = VIcon(
      widget.liked ? VIcons.heartF : VIcons.heart,
      size: widget.size,
      color: widget.liked ? widget.likedColor : widget.color,
    );
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (_c.isAnimating)
              Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _BurstPainter(_c.value, widget.likedColor))),
              ),
            Transform.scale(scale: _scale.value, child: child),
          ],
        ),
        child: icon,
      ),
    );
  }
}

/// A ring that opens and fades, and six dots that fly out and shrink.
class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // The ring: from the heart's edge to twice its size, thinning as it goes.
    final ring = (t / .55).clamp(0.0, 1.0);
    if (ring < 1) {
      canvas.drawCircle(
        centre,
        r * (1 + ring * 1.1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - ring)
          ..color = color.withValues(alpha: .6 * (1 - ring)),
      );
    }
    // The dots: out from the middle, alternating brand pink and the like colour.
    final d = ((t - .15) / .85).clamp(0.0, 1.0);
    if (d > 0 && d < 1) {
      for (var i = 0; i < 6; i++) {
        final a = -math.pi / 2 + i * math.pi / 3;
        final dist = r * (1.1 + Curves.easeOut.transform(d) * 1.2);
        canvas.drawCircle(
          centre + Offset(math.cos(a), math.sin(a)) * dist,
          2.4 * (1 - d),
          Paint()..color = (i.isEven ? color : AppColors.gradient.colors.last).withValues(alpha: 1 - d * .6),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t || old.color != color;
}

class WaveHand extends StatefulWidget {
  const WaveHand({super.key, required this.waving, this.size = 18, this.color});

  /// On: wave now and keep waving; off: finish the current swing and rest.
  final bool waving;
  final double size;
  final Color? color;

  @override
  State<WaveHand> createState() => _WaveHandState();
}

class _WaveHandState extends State<WaveHand> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didUpdateWidget(WaveHand old) {
    super.didUpdateWidget(old);
    if (widget.waving == old.waving || VibraMotion.reduced(context)) return;
    if (widget.waving) {
      _c.repeat();
    } else if (_c.isAnimating) {
      // Let the swing in progress finish, so the hand never snaps back.
      _c.forward().then((_) {
        if (mounted) _c.value = 0;
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    // Swings from the wrist (bottom right of the hand), easing out as each wave ends.
    builder: (context, child) => Transform.rotate(
      angle: math.sin(_c.value * math.pi * 4) * .45 * (1 - _c.value * .4),
      alignment: const Alignment(.55, .8),
      child: child,
    ),
    child: VIcon(VIcons.wave, size: widget.size, color: widget.color),
  );
}
