import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/home_screen/bento/bento_tile.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/location_alarms/location_flow.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// The location alarm Home shows: the first one switched on, else the
/// first saved (so it can be switched back on), else none.
LocationAlarm? homeLocationAlarm(List<LocationAlarm> all) {
  for (final a in all) {
    if (a.enabled) return a;
  }
  return all.isEmpty ? null : all.first;
}

/// Location alarm (2 columns): a drawn mini map over the place's name,
/// "Rings within 300 m · 4.2 km away" and its switch. Tap → Location
/// alarms; the switch toggles the alarm without opening the screen. With
/// no places: "Add a place" → Pick a place.
class LocationTile extends ConsumerWidget {
  const LocationTile({super.key});

  static void _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(appRoute<void>(screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final alarm = homeLocationAlarm(ref.watch(locationAlarmsProvider));

    final String title;
    final String subtitle;
    Widget? trailing;
    if (alarm == null) {
      title = l10n.addAPlace;
      subtitle = l10n.gsLocationSub;
    } else {
      final metres = alarm.enabled
          ? ref.watch(locationTrackerProvider).distanceTo(alarm)
          : null;
      title = alarm.name;
      subtitle = [
        l10n.ringsWithin(
          LocaleFormats.distanceOf(context, alarm.radius.toDouble()),
        ),
        if (metres != null)
          l10n.distanceAway(LocaleFormats.distanceOf(context, metres)),
      ].join(' · ');
      trailing = AppSwitch(
        value: alarm.enabled,
        label: alarm.name,
        onChanged: (v) =>
            ref.read(locationAlarmsProvider.notifier).setEnabled(alarm.id, v),
      );
    }

    return BentoTile(
      padding: EdgeInsets.zero,
      onTap: () => alarm == null
          ? LocationFlow.start(context)
          : _push(context, const LocationListScreen()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 70,
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: MiniMapPainter(
                  land: t.mapLand,
                  road: t.mapRoad,
                  place: t.primary,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label: '$title, $subtitle',
                    excludeSemantics: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(15, FontWeight.w800, t.text),
                        ),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ts(12, FontWeight.w400, t.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 10), trailing],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Land, a curved road (8 wide), a straight road (6 wide) and the place:
/// a dashed circle r 22 (primary at 15% fill, 1 px dashed primary edge)
/// with a dot r 5, at 76% across.
class MiniMapPainter extends CustomPainter {
  MiniMapPainter({required this.land, required this.road, required this.place});

  final Color land;
  final Color road;
  final Color place;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = land);

    final roadPaint = Paint()
      ..color = road
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;
    // A road sweeping from the lower left up to the right edge.
    canvas.drawPath(
      Path()
        ..moveTo(-10, h * 0.85)
        ..cubicTo(w * 0.30, h * 0.95, w * 0.45, h * 0.10, w + 10, h * 0.30),
      roadPaint..strokeWidth = 8,
    );
    // A straight road across, slightly tilted.
    canvas.drawLine(
      Offset(w * 0.18, -10),
      Offset(w * 0.40, h + 10),
      roadPaint..strokeWidth = 6,
    );

    final c = Offset(w * 0.76, h / 2);
    canvas.drawCircle(c, 22, Paint()..color = place.withValues(alpha: 0.15));
    final edge = Paint()
      ..color = place
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const dashes = 18;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 22),
        i * sweep,
        sweep * 0.55,
        false,
        edge,
      );
    }
    canvas.drawCircle(c, 5, Paint()..color = place);
  }

  @override
  bool shouldRepaint(MiniMapPainter old) =>
      old.land != land || old.road != road || old.place != place;
}
