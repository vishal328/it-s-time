import 'package:its_time/l10n/app_localizations.dart';

/// Heading maths for the compass screen.
class CompassMath {
  CompassMath._();

  /// 0–360 (exclusive).
  static double normalize(double deg) => ((deg % 360) + 360) % 360;

  /// Shortest signed turn from [from] to [to], -180–180.
  static double delta(double from, double to) {
    final d = normalize(to - from);
    return d > 180 ? d - 360 : d;
  }

  /// Low-pass filter that goes the short way round 359° → 0°.
  static double smooth(double previous, double next, {double alpha = 0.15}) =>
      normalize(previous + delta(previous, next) * alpha);

  /// Rounded whole degrees, 0–359 ("360°" shows as "0°").
  static int degrees(double heading) => normalize(heading).round() % 360;

  /// 0 N, 1 NE … 7 NW: 8 sectors of 45°, centred on each direction.
  static int sector(double heading) => ((normalize(heading) + 22.5) ~/ 45) % 8;

  static String direction(AppLocalizations l, double heading) =>
      switch (sector(heading)) {
        0 => l.dirN,
        1 => l.dirNE,
        2 => l.dirE,
        3 => l.dirSE,
        4 => l.dirS,
        5 => l.dirSW,
        6 => l.dirW,
        _ => l.dirNW,
      };

  /// "21.17° N, 72.83° E".
  static String coordinates(double lat, double lng) {
    final ns = lat >= 0 ? 'N' : 'S';
    final ew = lng >= 0 ? 'E' : 'W';
    return '${lat.abs().toStringAsFixed(2)}° $ns, '
        '${lng.abs().toStringAsFixed(2)}° $ew';
  }
}

enum CompassAccuracy { high, medium, low }

/// ≤ 15° high, ≤ 30° medium, else low. No accuracy reported (iOS): high
/// while there is a heading.
CompassAccuracy? accuracyLevel(
  double? errorDegrees, {
  required bool hasHeading,
}) {
  if (!hasHeading) return null;
  if (errorDegrees == null || errorDegrees < 0) return CompassAccuracy.high;
  if (errorDegrees <= 15) return CompassAccuracy.high;
  if (errorDegrees <= 30) return CompassAccuracy.medium;
  return CompassAccuracy.low;
}
