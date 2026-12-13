// The opening: the native splash's small "v." becomes the full "vibra." wordmark.
//
// Android (and iOS) show the white "v." on the brand purple while the app starts. The first Flutter
// frame draws that same mark in the same place, then:
//   1. the v shrinks into the first letter of the wordmark,
//   2. the dot glides right to become the period and pulls "ibra" out behind it,
//   3. a short hold, then the intro fades into the app.
// It plays while the app gets ready (saved config and session, see providers.dart and session.dart),
// so it adds no waiting: about 0.9 s in all. If the app still isn't ready (a first launch on a slow
// network), the wordmark stays with a small loader until it is, for at most LaunchIntro.maxWait; then
// the app's own loading screen takes over. Reduced motion: no morph, just a fade.
// The letters are the wordmark's own outlines (assets/brand/vibra-wordmark-white.svg), drawn as paths
// so the first frame needs no asset loading.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session.dart';
import '../providers.dart';
import '../theme/app_colors.dart';
import 'ui_state.dart';
import 'vibra_loader.dart';

class LaunchIntro extends ConsumerStatefulWidget {
  const LaunchIntro({super.key, required this.child});
  final Widget child;

  /// Morph length; the hold and fade come after.
  static const morph = Duration(milliseconds: 620);
  static const fade = Duration(milliseconds: 240);

  /// The longest the finished wordmark waits for the app to be ready (a first launch on a slow network,
  /// a session renewal): then it hands over to the app's own loading screen instead of looking stuck.
  static const maxWait = Duration(milliseconds: 2500);

  @override
  ConsumerState<LaunchIntro> createState() => _LaunchIntroState();
}

class _LaunchIntroState extends ConsumerState<LaunchIntro> with TickerProviderStateMixin, UiStateMixin {
  // The morph's progress, driven frame by frame (see [_tick]).
  late final _morph = AnimationController(vsync: this, duration: LaunchIntro.morph);
  late final _fade = AnimationController(vsync: this, duration: LaunchIntro.fade);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  int _playedUs = 0;
  bool _started = false;
  bool _finishing = false;
  bool _done = false;
  bool _waiting = false;
  bool _gaveUp = false;
  Timer? _waitTimer;
  Timer? _holdTimer;
  Timer? _giveUpTimer;

  @override
  void initState() {
    super.initState();
    _fade.addStatusListener((s) {
      if (s == AnimationStatus.completed) ui.update(() => _done = true);
    });
  }

  // Each frame moves the morph on by at most ~1/30 s: on a busy start (the first frames are slow) it plays a
  // little slower instead of skipping straight to the wordmark.
  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds;
    _last = elapsed;
    _playedUs += math.min(dt, 34000);
    _morph.value = (_playedUs / LaunchIntro.morph.inMicroseconds).clamp(0.0, 1.0);
    if (_morph.value >= 1) {
      _ticker.stop();
      _maybeFinish();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Reduced motion: start on the finished wordmark.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _morph.value = 1;
      _maybeFinish();
    } else {
      // From the first frame (the native splash's twin): Android then drops its splash at once (MainActivity),
      // and the morph starts on the next frame, so none of it plays hidden behind the splash.
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_handOver()));
    }
  }

  static const _splash = MethodChannel('vibra/splash');

  Future<void> _handOver() async {
    try {
      await _splash.invokeMethod<void>('introShown').timeout(const Duration(milliseconds: 500));
    } catch (_) {
      // iOS (its launch screen goes on the first frame), tests, or a slow reply: just start.
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_ticker.isActive && _morph.value < 1) _ticker.start();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  bool get _ready {
    final launch = ref.read(launchStateProvider).status;
    final session = ref.read(sessionProvider).status;
    return launch != LaunchStatus.loading && session != SessionStatus.unknown;
  }

  void _maybeFinish() {
    if (_morph.value < 1 || _finishing || _done) return;
    if (!_ready && !_gaveUp) {
      // Still getting ready: a small loader, unless it's only a moment; past maxWait the app's loading
      // screen (behind the intro) takes over.
      _waitTimer ??= Timer(const Duration(milliseconds: 400), () {
        if (mounted && !_finishing) ui.update(() => _waiting = true);
      });
      _giveUpTimer ??= Timer(LaunchIntro.maxWait, () {
        _gaveUp = true;
        if (mounted) _maybeFinish();
      });
      return;
    }
    _finishing = true;
    _waitTimer?.cancel();
    _giveUpTimer?.cancel();
    // A beat on the full wordmark before it hands over.
    _holdTimer = Timer(const Duration(milliseconds: 120), () {
      if (mounted) _fade.forward();
    });
  }

  @override
  void dispose() {
    _waitTimer?.cancel();
    _holdTimer?.cancel();
    _giveUpTimer?.cancel();
    _ticker.dispose();
    _morph.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Ready may come before or after the morph ends.
    ref.listen(launchStateProvider.select((s) => s.status), (_, _) => _maybeFinish());
    ref.listen(sessionProvider.select((s) => s.status), (_, _) => _maybeFinish());
    return Stack(
      children: [
        widget.child,
        if (!_done)
          Positioned.fill(
            child: IgnorePointer(
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: const SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                ),
                child: FadeTransition(
                  key: const Key('launch-intro'),
                  opacity: ReverseAnimation(_fade),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Semantics(
                          label: 'Vibra',
                          child: CustomPaint(painter: _IntroPainter(_morph)),
                        ),
                      ),
                      if (_waiting) const Align(alignment: Alignment(0, .32), child: VibraLoader(size: 30, onBrand: true)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _IntroPainter extends CustomPainter {
  _IntroPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  static final _vLetter = _v();
  static final _rest = Path()
    ..addPath(_i(), Offset.zero)
    ..addPath(_b(), Offset.zero)
    ..addPath(_r(), Offset.zero)
    ..addPath(_a(), Offset.zero);

  // The mark's V (1024 units, as in the icon): a round stroke and the dot.
  static final _markV = Path()
    ..moveTo(292, 372)
    ..lineTo(452, 676)
    ..lineTo(612, 372);

  static double _seg(double v, double a, double b, [Curve curve = Curves.linear]) => curve.transform(((v - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    final c = size.center(Offset.zero);
    final rect = Offset.zero & size;

    // The splash's solid purple, warming into the brand gradient.
    canvas.drawRect(rect, Paint()..color = AppColors.splash);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = AppColors.gradient.createShader(rect)
        ..color = AppColors.splashMark.withValues(alpha: _seg(v, 0, 1, Curves.easeOut)),
    );

    // Where things are. Native: the icon is a 288 pt box in the middle, the mark scaled .62 about (523, 507).
    const m0 = 288 / 1024 * .62;
    final wordWidth = (size.width * .56).clamp(160.0, 240.0);
    final w = wordWidth / 2662; // wordmark units -> points
    const fit = 546 / 452; // mark V height -> the wordmark's v height
    final m1 = w * fit;
    Offset word(Offset q) => c + (q - const Offset(1321, -372)) * w;
    final a0 = c + (const Offset(452, 750) - const Offset(523, 507)) * m0;
    final a1 = word(Offset.zero.translate(291, 0));

    final move = _seg(v, 0, .6, Curves.easeInOutCubic);
    final m = m0 + (m1 - m0) * move;
    final anchor = Offset.lerp(a0, a1, move)!;

    // 1. The v: the mark's stroke, crossfading into the wordmark's letter as it lands.
    final letter = _seg(v, .32, .6);
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.scale(m);
    canvas.translate(-452, -750);
    canvas.drawPath(
      _markV,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 148
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.splashMark.withValues(alpha: 1 - letter),
    );
    canvas.restore();
    if (letter > 0) {
      canvas.save();
      canvas.translate(anchor.dx, anchor.dy);
      canvas.scale(m / fit);
      canvas.translate(-291, 0);
      canvas.drawPath(_vLetter, Paint()..color = AppColors.splashMark.withValues(alpha: letter));
      canvas.restore();
    }

    // 2. The dot glides to the period.
    final glide = _seg(v, .12, .86, Curves.easeInOutCubic);
    final d0 = a0 + (const Offset(752, 640) - const Offset(452, 750)) * m0;
    final d1 = word(const Offset(2424, -92));
    final dot = Offset.lerp(d0, d1, glide)!;
    final r = 76 * m0 + (92 * w - 76 * m0) * glide;

    // ...pulling "ibra" out behind it.
    final reveal = _seg(v, .3, .8);
    if (reveal > 0) {
      canvas.save();
      final left = word(const Offset(549, 0)).dx;
      canvas.clipRect(Rect.fromLTRB(left, 0, (dot.dx - r * .2).clamp(left, size.width), size.height));
      canvas.translate(word(Offset.zero).dx, word(Offset.zero).dy);
      canvas.scale(w);
      canvas.drawPath(_rest, Paint()..color = AppColors.splashMark.withValues(alpha: reveal));
      canvas.restore();
    }
    // On the brand gradient the period stays white (the logo kit: pink only on white or dark).
    canvas.drawCircle(dot, r, Paint()..color = AppColors.splashMark);
  }

  @override
  bool shouldRepaint(_IntroPainter old) => old.t != t;
}

// The wordmark's letters (Plus Jakarta Sans ExtraBold outlines, from assets/brand/vibra-wordmark-white.svg;
// units: baseline at y 0, letters placed as in the file).
Path _v() => Path()
  ..moveTo(226, 0)
  ..lineTo(11, -546)
  ..lineTo(173, -546)
  ..lineTo(322, -133)
  ..lineTo(260, -133)
  ..lineTo(409, -546)
  ..lineTo(571, -546)
  ..lineTo(356, 0)
  ..close();
Path _i() => Path()
  ..moveTo(604, 0)
  ..lineTo(604, -546)
  ..lineTo(754, -546)
  ..lineTo(754, 0)
  ..close()
  ..moveTo(604, -595)
  ..lineTo(604, -745)
  ..lineTo(754, -745)
  ..lineTo(754, -595)
  ..close();
Path _b() => Path()
  ..moveTo(1137, 12)
  ..quadraticBezierTo(1081, 12, 1033.5, -8.5)
  ..quadraticBezierTo(986, -29, 957, -69)
  ..lineTo(971, -100)
  ..lineTo(971, 0)
  ..lineTo(831, 0)
  ..lineTo(831, -757)
  ..lineTo(981, -757)
  ..lineTo(981, -442)
  ..lineTo(958, -472)
  ..quadraticBezierTo(985, -513, 1031.5, -535.5)
  ..quadraticBezierTo(1078, -558, 1138, -558)
  ..quadraticBezierTo(1216, -558, 1279, -520)
  ..quadraticBezierTo(1342, -482, 1379, -417.5)
  ..quadraticBezierTo(1416, -353, 1416, -273)
  ..quadraticBezierTo(1416, -194, 1379.5, -129)
  ..quadraticBezierTo(1343, -64, 1280, -26)
  ..quadraticBezierTo(1217, 12, 1137, 12)
  ..close()
  ..moveTo(1119, -123)
  ..quadraticBezierTo(1161, -123, 1193, -142)
  ..quadraticBezierTo(1225, -161, 1243, -195)
  ..quadraticBezierTo(1261, -229, 1261, -273)
  ..quadraticBezierTo(1261, -317, 1243, -350.5)
  ..quadraticBezierTo(1225, -384, 1193, -403.5)
  ..quadraticBezierTo(1161, -423, 1119, -423)
  ..quadraticBezierTo(1079, -423, 1047.5, -404)
  ..quadraticBezierTo(1016, -385, 998.5, -351)
  ..quadraticBezierTo(981, -317, 981, -273)
  ..quadraticBezierTo(981, -229, 998.5, -195)
  ..quadraticBezierTo(1016, -161, 1047.5, -142)
  ..quadraticBezierTo(1079, -123, 1119, -123)
  ..close();
Path _r() => Path()
  ..moveTo(1471, 0)
  ..lineTo(1471, -546)
  ..lineTo(1611, -546)
  ..lineTo(1611, -415)
  ..lineTo(1601, -434)
  ..quadraticBezierTo(1619, -503, 1660.5, -527.5)
  ..quadraticBezierTo(1702, -552, 1759, -552)
  ..lineTo(1791, -552)
  ..lineTo(1791, -422)
  ..lineTo(1744, -422)
  ..quadraticBezierTo(1689, -422, 1655, -388.5)
  ..quadraticBezierTo(1621, -355, 1621, -294)
  ..lineTo(1621, 0)
  ..close();
Path _a() => Path()
  ..moveTo(1993, 12)
  ..quadraticBezierTo(1934, 12, 1891, -7)
  ..quadraticBezierTo(1848, -26, 1825, -61.5)
  ..quadraticBezierTo(1802, -97, 1802, -146)
  ..quadraticBezierTo(1802, -192, 1823, -227.5)
  ..quadraticBezierTo(1844, -263, 1887.5, -287)
  ..quadraticBezierTo(1931, -311, 1996, -321)
  ..lineTo(2163, -348)
  ..lineTo(2163, -238)
  ..lineTo(2023, -213)
  ..quadraticBezierTo(1991, -207, 1974, -192.5)
  ..quadraticBezierTo(1957, -178, 1957, -151)
  ..quadraticBezierTo(1957, -126, 1976, -112)
  ..quadraticBezierTo(1995, -98, 2023, -98)
  ..quadraticBezierTo(2060, -98, 2088, -114)
  ..quadraticBezierTo(2116, -130, 2131.5, -157.5)
  ..quadraticBezierTo(2147, -185, 2147, -218)
  ..lineTo(2147, -360)
  ..quadraticBezierTo(2147, -391, 2122.5, -412)
  ..quadraticBezierTo(2098, -433, 2056, -433)
  ..quadraticBezierTo(2016, -433, 1985.5, -411)
  ..quadraticBezierTo(1955, -389, 1941, -353)
  ..lineTo(1821, -410)
  ..quadraticBezierTo(1837, -456, 1872, -489)
  ..quadraticBezierTo(1907, -522, 1956, -540)
  ..quadraticBezierTo(2005, -558, 2063, -558)
  ..quadraticBezierTo(2132, -558, 2185, -533)
  ..quadraticBezierTo(2238, -508, 2267.5, -463.5)
  ..quadraticBezierTo(2297, -419, 2297, -360)
  ..lineTo(2297, 0)
  ..lineTo(2157, 0)
  ..lineTo(2157, -88)
  ..lineTo(2191, -94)
  ..quadraticBezierTo(2167, -58, 2138, -34.5)
  ..quadraticBezierTo(2109, -11, 2073, 0.5)
  ..quadraticBezierTo(2037, 12, 1993, 12)
  ..close();
