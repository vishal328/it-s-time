import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/map_config.dart';
import 'package:latlong2/latlong.dart' hide Path;

/// Shared pieces of the location maps (design "Location alarm" row).

const _navy = Color(0xFF0F172A);

/// Secondary blue of the "me" dot.
const meBlue = Color(0xFF3B82F6);

/// Live green.
const liveGreen = Color(0xFF16A34A);

/// Map button shadow: 0 6 16 rgba(15,23,42,.18).
const mapButtonShadow = [
  BoxShadow(color: Color(0x2E0F172A), offset: Offset(0, 6), blurRadius: 16),
];

/// Map scale: metres per screen pixel at [zoom] and [latitude] (256 px
/// tiles, Web Mercator).
double metresPerPixel(double latitude, double zoom) =>
    40075016.686 *
    math.cos(latitude * math.pi / 180) /
    (256 * math.pow(2, zoom));

/// Zoom at which a [radius] metre circle is [pixels] across its radius.
double zoomForRadius(double latitude, num radius, {double pixels = 90}) {
  final z =
      math.log(
        40075016.686 *
            math.cos(latitude * math.pi / 180) /
            (256 * radius / pixels),
      ) /
      math.ln2;
  return z.clamp(3.0, 18.0);
}

/// "21.1959° N, 72.7933° E".
String coordinatesText(LatLng p) {
  String part(double v, String pos, String neg) =>
      '${v.abs().toStringAsFixed(4)}° ${v >= 0 ? pos : neg}';
  return '${part(p.latitude, 'N', 'S')}, ${part(p.longitude, 'E', 'W')}';
}

/// Teardrop pin 36 × 49 at [scale]: fill [color], 2.5 white stroke and a
/// white dot r 6.5 at the head. The tip is at the bottom centre.
class PlacePin extends StatelessWidget {
  const PlacePin({
    super.key,
    this.scale = 1,
    this.color,
    this.dotColor = Colors.white,
    this.strokeColor = Colors.white,
  });

  final double scale;
  final Color? color;
  final Color dotColor;
  final Color strokeColor;

  static Size sizeAt(double scale) => Size(38.5 * scale, 50.5 * scale);

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: sizeAt(scale),
    painter: _PinPainter(
      scale: scale,
      fill: color ?? context.tokens.primary,
      dot: dotColor,
      stroke: strokeColor,
    ),
  );
}

class _PinPainter extends CustomPainter {
  const _PinPainter({
    required this.scale,
    required this.fill,
    required this.dot,
    required this.stroke,
  });

  final double scale;
  final Color fill;
  final Color dot;
  final Color stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(size.width / 2, size.height - 1.25 * scale)
      ..scale(scale);
    // Design path: M0 0 c0 0 -18 -18 -18 -31 a18 18 0 0 1 36 0
    // c0 13 -18 31 -18 31z
    final path = Path()
      ..moveTo(0, 0)
      ..cubicTo(0, 0, -18, -18, -18, -31)
      ..arcToPoint(const Offset(18, -31), radius: const Radius.circular(18))
      ..cubicTo(18, -18, 0, 0, 0, 0)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(const Offset(0, -31), 6.5, Paint()..color = dot)
      ..restore();
  }

  @override
  bool shouldRepaint(_PinPainter old) =>
      old.scale != scale ||
      old.fill != fill ||
      old.dot != dot ||
      old.stroke != stroke;
}

/// Pin shadow: ellipse 24 × 8, navy 25%.
class PinShadow extends StatelessWidget {
  const PinShadow({super.key, this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context) => Container(
    width: 24 * scale,
    height: 8 * scale,
    decoration: BoxDecoration(
      color: _navy.withValues(alpha: .25),
      borderRadius: BorderRadius.all(Radius.elliptical(12 * scale, 4 * scale)),
    ),
  );
}

/// You: a 16 secondary dot with a 3 white ring in a 36 halo (18%).
class MeDot extends StatelessWidget {
  const MeDot({super.key, this.color = meBlue, this.ring = Colors.white});

  final Color color;
  final Color ring;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .18),
      shape: BoxShape.circle,
    ),
    child: Container(
      width: 19,
      height: 19,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: 3),
      ),
    ),
  );
}

/// Map marker for [MeDot].
Marker meMarker(LatLng p, {Color color = meBlue, Color ring = Colors.white}) =>
    Marker(
      point: p,
      width: 36,
      height: 36,
      child: MeDot(color: color, ring: ring),
    );

/// Map marker for a [PlacePin] whose tip is on [p].
Marker pinMarker(LatLng p, {double scale = 1, Color? color, Color? dot}) {
  final size = PlacePin.sizeAt(scale);
  return Marker(
    point: p,
    width: size.width,
    height: size.height,
    alignment: Alignment.topCenter,
    child: PlacePin(scale: scale, color: color, dotColor: dot ?? Colors.white),
  );
}

/// One ring circle: [metres] around [point].
@immutable
class Ring {
  const Ring(
    this.point,
    this.metres, {
    this.fillOpacity = .14,
    this.color,
    this.strokeOpacity = 1,
  });

  final LatLng point;
  final double metres;
  final double fillOpacity;
  final Color? color;
  final double strokeOpacity;
}

/// Ring circles in metres: fill primary 14%, 2 px primary border dashed
/// 6/5 (flutter_map draws no dashed circles, so this layer paints them).
class RingLayer extends StatelessWidget {
  const RingLayer({super.key, required this.rings});

  final List<Ring> rings;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final primary = context.tokens.primary;
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _RingPainter([
          for (final r in rings)
            (
              camera.latLngToScreenOffset(r.point),
              r.metres / metresPerPixel(r.point.latitude, camera.zoom),
              r.color ?? primary,
              r.fillOpacity,
              r.strokeOpacity,
            ),
        ]),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.rings);

  final List<(Offset, double, Color, double, double)> rings;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (c, radius, color, fill, strokeAlpha) in rings) {
      if (radius <= 0) continue;
      canvas.drawCircle(
        c,
        radius,
        Paint()..color = color.withValues(alpha: fill),
      );
      final stroke = Paint()
        ..color = color.withValues(alpha: strokeAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      final path = Path()..addOval(Rect.fromCircle(center: c, radius: radius));
      for (final metric in path.computeMetrics()) {
        var d = 0.0;
        while (d < metric.length) {
          canvas.drawPath(metric.extractPath(d, d + 6), stroke);
          d += 11;
        }
      }
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => true;
}

/// Route from you to the place: white 9 under primary 5, round caps.
PolylineLayer routeLayer(BuildContext context, LatLng from, LatLng to) =>
    PolylineLayer(
      polylines: [
        Polyline(
          points: [from, to],
          strokeWidth: 9,
          color: Colors.white.withValues(alpha: .9),
        ),
        Polyline(
          points: [from, to],
          strokeWidth: 5,
          color: context.tokens.primary,
        ),
      ],
    );

/// A map of [type] tiles with [children] on top. [interactive] off for
/// thumbnails and strips.
class PlaceMap extends StatelessWidget {
  const PlaceMap({
    super.key,
    required this.center,
    required this.zoom,
    required this.children,
    this.type = MapType.standard,
    this.controller,
    this.interactive = false,
    this.onPositionChanged,
    this.onMapReady,
    this.tileOpacity = 1,
    this.background,
    this.fit,
  });

  final LatLng center;
  final double zoom;
  final List<Widget> children;
  final MapType type;
  final MapController? controller;
  final bool interactive;
  final void Function(MapCamera, bool)? onPositionChanged;
  final VoidCallback? onMapReady;
  final double tileOpacity;
  final Color? background;

  /// Fit these bounds first (with padding), instead of [center]/[zoom].
  final CameraFit? fit;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        initialCameraFit: fit,
        minZoom: 3,
        maxZoom: 19,
        backgroundColor: background ?? t.mapLand,
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onPositionChanged: onPositionChanged,
        onMapReady: onMapReady,
      ),
      children: [
        MapTiles(type: type, opacity: tileOpacity),
        ...children,
      ],
    );
  }
}

/// 48 × 48 map button, radius 16, surface with the map shadow.
class MapRoundButton extends StatelessWidget {
  const MapRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return MapSurface(
      label: label,
      onTap: onTap,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: AppIcon(icon, size: 22, color: iconColor ?? t.text),
        ),
      ),
    );
  }
}

/// Surface, radius 16, map shadow, ink: the base of the map controls.
class MapSurface extends StatelessWidget {
  const MapSurface({
    super.key,
    required this.child,
    this.label,
    this.onTap,
    this.radius = 16,
  });

  final Widget child;
  final String? label;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Semantics(
      button: onTap != null,
      label: label,
      excludeSemantics: label != null,
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: r, boxShadow: mapButtonShadow),
        child: Material(
          color: context.tokens.surface,
          borderRadius: r,
          child: InkWell(borderRadius: r, onTap: onTap, child: child),
        ),
      ),
    );
  }
}

/// The map type's name ("Standard").
String mapTypeName(BuildContext context, MapType type) {
  final l10n = context.l10n;
  return switch (type) {
    MapType.standard => l10n.mapStandard,
    MapType.satellite => l10n.mapSatellite,
    MapType.terrain => l10n.mapTerrain,
    MapType.transit => l10n.mapTransit,
  };
}

/// Height 48: `layers` 20 tintText and the type's name 13/800. Opens the
/// Map type sheet.
class MapTypeButton extends StatelessWidget {
  const MapTypeButton({super.key, required this.type, required this.onTap});

  final MapType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = mapTypeName(context, type);
    return MapSurface(
      label: context.l10n.mapTypeChange(name),
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            AppIcon('layers', size: 20, color: t.tintText),
            Text(name, style: ts(13, FontWeight.w800, t.text)),
          ],
        ),
      ),
    );
  }
}

/// The tile credit, 10 px #475569 on white 88%. Required by the licences.
class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key, required this.type});

  final MapType type;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .88),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      MapTypeConfig.of(type).attribution,
      style: ts(10, FontWeight.w400, const Color(0xFF475569)),
    ),
  );
}

/// Steps header: 44 back, "STEP n OF 3 · TITLE" 12/800 tintText and three
/// 5 px bars. [title] alone (22/700) hides the steps, for editing.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.step,
    required this.title,
    required this.onBack,
    this.editTitle,
    this.trailing,
  });

  final int step;
  final String title;
  final VoidCallback onBack;

  /// Shown instead of the steps ("Edit location alarm").
  final String? editTitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 8,
        16,
        0,
      ),
      child: Row(
        spacing: 12,
        children: [
          SquareBackButton(onTap: onBack),
          Expanded(
            child: editTitle != null
                ? Semantics(
                    header: true,
                    child: Text(
                      editTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(22, FontWeight.w700, t.text, height: 1.2),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          stepTitle(l10n, step, title),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(12, FontWeight.w800, t.tintText),
                        ),
                      ),
                      StepBars(current: step, total: 3),
                    ],
                  ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// "STEP 2 OF 3 · CONFIRM THE ADDRESS".
String stepTitle(AppLocalizations l10n, int step, String title) =>
    '${l10n.stepLabel(step, 3)} · $title'.toUpperCase();

/// Type tile: type colour with a white icon.
class TypeTile extends StatelessWidget {
  const TypeTile({
    super.key,
    required this.type,
    this.size = 44,
    this.radius = 14,
    this.iconSize = 22,
    this.icon,
  });

  final PlaceType type;
  final double size;
  final double radius;
  final double iconSize;

  /// In place of the type's icon (`logout` for leaving).
  final String? icon;

  @override
  Widget build(BuildContext context) => IconTile(
    icon: icon ?? type.icon,
    size: size,
    radius: radius,
    iconSize: iconSize,
    background: type.color,
    iconColor: Colors.white,
  );
}

/// Progress to the ring: 8 px track (surface2), #38BDF8 → primary fill and
/// a 16 white knob with a 3 primary border.
class TripProgress extends StatelessWidget {
  const TripProgress({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final v = value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()}%',
      child: SizedBox(
        height: 16,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: t.surface2,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  width: w * v,
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: LinearGradient(
                      colors: [const Color(0xFF38BDF8), t.primary],
                    ),
                  ),
                ),
                Positioned(
                  left: w * v - 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.primary, width: 3),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Green dot with a soft ring ("Live", "Tracking").
class LiveDot extends StatelessWidget {
  const LiveDot({super.key, this.ring = 3});

  final double ring;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(
      color: liveGreen,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(color: liveGreen.withValues(alpha: .2), spreadRadius: ring),
      ],
    ),
  );
}

/// Navy label on the map ("Drag the map …", "Rings here · 300 m").
class MapLabel extends StatelessWidget {
  const MapLabel({super.key, required this.text, this.icon, this.height = 30});

  final String text;
  final String? icon;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: EdgeInsets.symmetric(horizontal: icon == null ? 10 : 12),
    decoration: BoxDecoration(
      color: _navy,
      borderRadius: BorderRadius.circular(height / 2),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (icon != null) AppIcon(icon!, size: 13, color: Colors.white),
        Text(
          text,
          style: ts(
            12,
            icon == null ? FontWeight.w800 : FontWeight.w700,
            Colors.white,
          ),
        ),
      ],
    ),
  );
}
