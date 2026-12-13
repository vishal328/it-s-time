import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_arrived_screen.dart';
import 'package:its_time/modules/location_alarms/location_confirm_screen.dart'
    show otherPlaceLayers;
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_search_screen.dart'
    show showLocationDenied;
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/location_alarms/map_config.dart';
import 'package:its_time/modules/location_alarms/map_type_sheet.dart';
import 'package:its_time/modules/location_alarms/widgets/map_widgets.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Design "LocationTracking": the map with the route, ring and pin, and
/// the sheet with how far, how long, progress, Ring now and Stop tracking.
class LocationTrackingScreen extends ConsumerStatefulWidget {
  const LocationTrackingScreen({super.key, required this.alarmId});

  final String alarmId;

  @override
  ConsumerState<LocationTrackingScreen> createState() =>
      _LocationTrackingScreenState();
}

class _LocationTrackingScreenState
    extends ConsumerState<LocationTrackingScreen> {
  final _map = MapController();
  bool _ready = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    final source = ref.read(locationSourceProvider);
    var access = await source.access();
    if (access == LocationAccess.denied) {
      access = await source.requestWhenInUse();
    }
    if (!mounted) return;
    if (access == LocationAccess.denied) {
      showLocationDenied(context);
      return;
    }
    final here =
        ref.read(locationTrackerProvider).fix?.point ?? await source.current();
    if (here != null && mounted && _ready) _map.move(here, _map.camera.zoom);
  }

  Future<void> _ringNow(LocationAlarm alarm) async {
    final l10n = ref.read(notificationTextsProvider).l10n;
    final at = AppUtils.now();
    await ref
        .read(locationRingerProvider)
        .ring(
          alarm,
          alarm.trigger == RingTrigger.leave
              ? l10n.youveLeft
              : l10n.almostThere,
          alarm.name,
        );
    if (!mounted) return;
    await LocationArrivedScreen.open(context, alarm, at: at);
  }

  Future<void> _stop(LocationAlarm alarm) async {
    await ref.read(locationAlarmsProvider.notifier).setEnabled(alarm.id, false);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final pad = MediaQuery.paddingOf(context);
    final alarm = ref.watch(
      locationAlarmsProvider.select(
        (list) => list.where((a) => a.id == widget.alarmId).firstOrNull,
      ),
    );
    if (alarm == null) {
      return Scaffold(backgroundColor: t.bg);
    }
    final tracking = ref.watch(locationTrackerProvider);
    final settings = ref.watch(mapSettingsProvider);
    final alarms = ref.watch(locationAlarmsProvider);
    final me = tracking.fix?.point;
    final metres = tracking.distanceTo(alarm);
    final eta = metres == null ? null : etaMinutes(metres, tracking.speed);
    final now = AppUtils.now();
    final radiusText = LocaleFormats.distanceOf(
      context,
      alarm.radius.toDouble(),
    );
    if (settings.followMe && me != null && _ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _map.move(me, _map.camera.zoom);
      });
    }

    return StatusBarStyle(
      lightIcons: settings.type == MapType.satellite ? true : null,
      child: Scaffold(
        backgroundColor: t.bg,
        body: LayoutBuilder(
          builder: (context, box) {
            final mapHeight = math.min(520.0, box.maxHeight * .62);
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: mapHeight,
                  child: PlaceMap(
                    controller: _map,
                    interactive: true,
                    type: settings.type,
                    center: alarm.point,
                    zoom: zoomForRadius(
                      alarm.latitude,
                      alarm.radius,
                      pixels: 70,
                    ),
                    fit: me == null
                        ? null
                        : CameraFit.coordinates(
                            coordinates: [me, alarm.point],
                            padding: EdgeInsets.fromLTRB(
                              60,
                              pad.top + 110,
                              60,
                              80,
                            ),
                            maxZoom: 17,
                          ),
                    onMapReady: () => _ready = true,
                    children: [
                      ...otherPlaceLayers(settings, alarms, except: alarm.id),
                      RingLayer(
                        rings: [Ring(alarm.point, alarm.radius.toDouble())],
                      ),
                      if (me != null) routeLayer(context, me, alarm.point),
                      MarkerLayer(
                        markers: [
                          if (me != null) meMarker(me),
                          Marker(
                            point: alarm.point,
                            width: 200,
                            height: 90,
                            alignment: Alignment.topCenter,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              spacing: 6,
                              children: [
                                MapLabel(
                                  text: l10n.ringsHere(radiusText),
                                  height: 28,
                                ),
                                PlacePin(color: t.primary),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: pad.top + 4,
                  child: Row(
                    children: [
                      MapRoundButton(
                        icon: 'back',
                        label: l10n.back,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      MapSurface(
                        radius: 18,
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              const LiveDot(ring: 4),
                              Text(
                                l10n.trackingLabel,
                                style: ts(13, FontWeight.w800, liveGreen),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 10,
                  bottom: box.maxHeight - mapHeight + 24 + 10,
                  child: MapAttribution(type: settings.type),
                ),
                Positioned(
                  right: 16,
                  bottom: box.maxHeight - mapHeight + 24 + 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 10,
                    children: [
                      MapTypeButton(
                        type: settings.type,
                        onTap: () => showMapTypeSheet(context, tracking: true),
                      ),
                      MapRoundButton(
                        icon: 'locate',
                        label: l10n.useMyLocation,
                        iconColor: t.tintText,
                        onTap: _locate,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: mapHeight - 24,
                  bottom: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.bg,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(20, 10, 20, 26 + pad.bottom),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 5,
                              decoration: BoxDecoration(
                                color: t.border,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                          Row(
                            spacing: 12,
                            children: [
                              TypeTile(type: alarm.placeType),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.onTheWayTo,
                                      style: ts(12, FontWeight.w700, t.muted),
                                    ),
                                    Text(
                                      alarm.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ts(18, FontWeight.w800, t.text),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          _Stats(
                            toGo: metres == null
                                ? '—'
                                : LocaleFormats.distanceOf(context, metres),
                            about: eta == null ? '—' : l10n.minutesShort(eta),
                            arrive: eta == null
                                ? '—'
                                : LocaleFormats.formatTime(
                                    context,
                                    now.add(Duration(minutes: eta)),
                                  ),
                          ),
                          TripProgress(value: tracking.progressTo(alarm)),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              const AppIcon(
                                'battery',
                                size: 16,
                                color: liveGreen,
                              ),
                              Expanded(
                                child: Text(
                                  l10n.batterySaverOn,
                                  style: ts(13, FontWeight.w400, t.muted),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            spacing: 10,
                            children: [
                              // Flex 1 : 1.3.
                              Expanded(
                                flex: 10,
                                child: _SheetButton(
                                  icon: 'bell',
                                  label: l10n.ringNow,
                                  background: t.tint,
                                  color: t.tintText,
                                  onTap: () => _ringNow(alarm),
                                ),
                              ),
                              Expanded(
                                flex: 13,
                                child: _SheetButton(
                                  icon: 'x',
                                  label: l10n.stopTracking,
                                  background: t.dangerTint,
                                  color: t.danger,
                                  onTap: () => _stop(alarm),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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

/// Three columns with dividers: value 20/800 over a label 12 muted.
class _Stats extends StatelessWidget {
  const _Stats({required this.toGo, required this.about, required this.arrive});

  final String toGo;
  final String about;
  final String arrive;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    Widget col(String value, String label) => Expanded(
      child: Column(
        spacing: 2,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(20, FontWeight.w800, t.text),
          ),
          Text(label, style: ts(12, FontWeight.w400, t.muted)),
        ],
      ),
    );
    Widget divider() => Container(width: 1, color: t.border);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            col(toGo, l10n.toGo),
            divider(),
            col(about, l10n.aboutLabel),
            divider(),
            col(arrive, l10n.arriveLabel),
          ],
        ),
      ),
    );
  }
}

/// Height 56, radius 16, icon 20 and 16/700 on one line.
class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.color,
    required this.onTap,
  });

  final String icon;
  final String label;
  final Color background;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(16);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: r,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  AppIcon(icon, size: 20, color: color),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: ts(16, FontWeight.w700, color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
