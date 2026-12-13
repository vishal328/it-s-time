import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/home_screen/bento/bento_tile.dart';
import 'package:its_time/services/weather_service.dart';

/// The tile's sky: night, day or rain (Living Home palette).
enum WeatherSky { night, day, rain }

/// 160°, top-left to bottom-right, mostly downwards.
LinearGradient weatherGradient(WeatherSky sky) {
  final colors = switch (sky) {
    WeatherSky.night => const [Color(0xFF0B1736), Color(0xFF1E3A8A)],
    WeatherSky.day => const [Color(0xFF38BDF8), Color(0xFF2563EB)],
    WeatherSky.rain => const [Color(0xFF475569), Color(0xFF1E293B)],
  };
  final a = 160 * math.pi / 180;
  return LinearGradient(
    begin: Alignment(-math.sin(a), math.cos(a)),
    end: Alignment(math.sin(a), -math.cos(a)),
    colors: colors,
  );
}

WeatherSky skyOf(WeatherNow? w, DateTime now) {
  if (w == null) {
    return (now.hour >= 6 && now.hour < 18) ? WeatherSky.day : WeatherSky.night;
  }
  if (w.isRainy) return WeatherSky.rain;
  return w.isDay ? WeatherSky.day : WeatherSky.night;
}

/// "Windy" from 20 km/h, else the sky.
String weatherCondition(AppLocalizations l10n, WeatherNow w) {
  if (w.isWindy) return l10n.weatherWindy;
  return switch (w.kind) {
    WeatherKind.clear => l10n.weatherClear,
    WeatherKind.partlyCloudy => l10n.weatherPartlyCloudy,
    WeatherKind.cloudy => l10n.weatherCloudy,
    WeatherKind.fog => l10n.weatherFog,
    WeatherKind.drizzle => l10n.weatherDrizzle,
    WeatherKind.rain => l10n.weatherRain,
    WeatherKind.snow => l10n.weatherSnow,
    WeatherKind.storm => l10n.weatherStorm,
  };
}

const _cityColor = Color(0xFF93C5FD);

/// City, temperature and wind over a night / day / rain sky. No tap
/// target yet (there's no weather screen).
class WeatherTile extends ConsumerWidget {
  const WeatherTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final weather = ref.watch(weatherProvider).value;
    final sky = skyOf(weather, AppUtils.now());
    const white = Colors.white;

    final String label;
    final Widget body;
    if (weather == null) {
      label = l10n.weatherUnavailable;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 18 + 18),
          Text('--°', style: ts(36, FontWeight.w800, white, height: 1)),
          const SizedBox(height: 8),
          Text(
            l10n.weatherUnavailable,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ts(13, FontWeight.w600, white),
          ),
        ],
      );
    } else {
      final line = l10n.weatherLine(
        weatherCondition(l10n, weather),
        weather.windKmh,
      );
      label = [
        if (weather.city != null) weather.city!,
        '${weather.temperature}°',
        line,
      ].join(', ');
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            // Clear of the moon / sun.
            padding: const EdgeInsets.only(right: 34),
            child: Text(
              weather.city ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(13, FontWeight.w700, _cityColor),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '${weather.temperature}°',
            style: ts(36, FontWeight.w800, white, height: 1),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const AppIcon('wind', size: 15, color: white),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(13, FontWeight.w600, white),
                ),
              ),
            ],
          ),
        ],
      );
    }

    final gradient = weatherGradient(sky);
    return BentoTile(
      minHeight: bentoSmallHeight,
      gradient: gradient,
      semanticLabel: label,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: _SkyDecoration(
              sky: sky,
              tileColor: gradient.colors.first,
              // A still sky while there's no weather to show.
              twinkle: weather != null,
            ),
          ),
          Padding(padding: const EdgeInsets.all(14), child: body),
        ],
      ),
    );
  }
}

/// Night: 14 twinkling stars (opacity 1 → .3, 3 s, staggered) and a
/// crescent moon; day: a sun. Still with reduced motion.
class _SkyDecoration extends StatefulWidget {
  const _SkyDecoration({
    required this.sky,
    required this.tileColor,
    required this.twinkle,
  });

  final WeatherSky sky;
  final Color tileColor;
  final bool twinkle;

  @override
  State<_SkyDecoration> createState() => _SkyDecorationState();
}

class _SkyDecorationState extends State<_SkyDecoration>
    with SingleTickerProviderStateMixin {
  late final _twinkle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate =
        widget.twinkle &&
        widget.sky == WeatherSky.night &&
        !MediaQuery.disableAnimationsOf(context);
    if (animate && !_twinkle.isAnimating) {
      _twinkle.repeat();
    } else if (!animate && _twinkle.isAnimating) {
      _twinkle.stop();
      _twinkle.value = 0;
    }
  }

  @override
  void didUpdateWidget(_SkyDecoration old) {
    super.didUpdateWidget(old);
    if (old.sky != widget.sky || old.twinkle != widget.twinkle) {
      didChangeDependencies();
    }
  }

  @override
  void dispose() {
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _SkyPainter(
        sky: widget.sky,
        tileColor: widget.tileColor,
        twinkle: _twinkle,
      ),
    ),
  );
}

/// Star spots as fractions of the tile; the text sits over the lower left.
const _stars = [
  (0.10, 0.08),
  (0.30, 0.05),
  (0.48, 0.12),
  (0.58, 0.04),
  (0.92, 0.10),
  (0.88, 0.40),
  (0.62, 0.30),
  (0.40, 0.26),
  (0.76, 0.56),
  (0.95, 0.68),
  (0.70, 0.80),
  (0.86, 0.90),
  (0.52, 0.92),
  (0.22, 0.30),
];

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required this.sky,
    required this.tileColor,
    required this.twinkle,
  }) : super(repaint: twinkle);

  final WeatherSky sky;
  final Color tileColor;
  final Animation<double> twinkle;

  @override
  void paint(Canvas canvas, Size size) {
    // Moon / sun at (128, 34), kept inside narrow tiles.
    final c = Offset(math.min(128, size.width - 28), 34);
    switch (sky) {
      case WeatherSky.night:
        for (var i = 0; i < _stars.length; i++) {
          final (x, y) = _stars[i];
          // Each star fades 1 → .3 → 1 over 3 s, out of step with the rest.
          final phase = (twinkle.value + i / _stars.length) % 1;
          final opacity = twinkle.isAnimating
              ? 1 - 0.7 * (1 - (2 * phase - 1).abs())
              : 1.0;
          canvas.drawCircle(
            Offset(x * size.width, y * size.height),
            1,
            Paint()..color = Colors.white.withValues(alpha: opacity),
          );
        }
        final moon = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: c, radius: 14)),
          Path()..addOval(
            Rect.fromCircle(center: c + const Offset(7, -5), radius: 12),
          ),
        );
        canvas.drawPath(moon, Paint()..color = const Color(0xFFF1F5F9));
      case WeatherSky.day:
        canvas.drawCircle(c, 14, Paint()..color = const Color(0xFFFDE68A));
      case WeatherSky.rain:
        break;
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.sky != sky || old.tileColor != tileColor;
}
