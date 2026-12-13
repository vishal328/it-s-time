import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarm_ring/alarm_ring_view.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/location_alarms/location_tracking_screen.dart';
import 'package:its_time/modules/location_alarms/widgets/map_widgets.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Design "LocationArrived": the full-screen ring. "You're almost there!"
/// (or "You've left!"), the place, a mini map, Open map, Remind at 100 m
/// and "I'm here, stop alarm".
class LocationArrivedScreen extends ConsumerStatefulWidget {
  const LocationArrivedScreen({
    super.key,
    required this.alarm,
    required this.at,
  });

  final LocationAlarm alarm;

  /// When it rang.
  final DateTime at;

  /// "Remind at 100 m" rings again this close.
  static const remindMetres = 100;

  static final _showing = <String>{};

  /// Shown already for this place.
  static bool isShowing(String id) => _showing.contains(id);

  /// Pushes the ring screen for [alarm] unless it's up already.
  static Future<void> open(
    BuildContext context,
    LocationAlarm alarm, {
    required DateTime at,
  }) async {
    if (isShowing(alarm.id)) return;
    await Navigator.of(context).push(
      appRoute<void>(
        LocationArrivedScreen(alarm: alarm, at: at),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  ConsumerState<LocationArrivedScreen> createState() =>
      _LocationArrivedScreenState();
}

class _LocationArrivedScreenState extends ConsumerState<LocationArrivedScreen> {
  LocationAlarm get _alarm => widget.alarm;

  @override
  void initState() {
    super.initState();
    LocationArrivedScreen._showing.add(_alarm.id);
  }

  @override
  void dispose() {
    LocationArrivedScreen._showing.remove(_alarm.id);
    super.dispose();
  }

  /// Never throws: the buttons must always leave this screen.
  Future<void> _stop() async {
    try {
      await ref
          .read(locationRingerProvider)
          .stop(_alarm)
          .timeout(const Duration(seconds: 5));
    } on Object catch (e, st) {
      AppLog.error('Location alarm not stopped', e, st);
    }
  }

  Future<void> _openMap() async {
    await _stop();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      appRoute<void>(LocationTrackingScreen(alarmId: _alarm.id)),
    );
  }

  Future<void> _remind() async {
    await _stop();
    try {
      await ref
          .read(locationAlarmsProvider.notifier)
          .remindAt(_alarm.id, LocationArrivedScreen.remindMetres);
      ref.read(locationTrackerProvider.notifier).refresh();
    } on Object catch (e, st) {
      AppLog.error('Remind later not set', e, st);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _done() async {
    await _stop();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final padding = MediaQuery.paddingOf(context);
    const white = AppColors.white;
    final leave = _alarm.trigger == RingTrigger.leave;
    final metres =
        ref.watch(locationTrackerProvider).distanceTo(_alarm) ??
        _alarm.radius.toDouble();
    final distance = LocaleFormats.distanceOf(context, metres);
    final sub = leave
        ? (_alarm.note.isNotEmpty ? _alarm.note : l10n.dontForgetAnything)
        : l10n.getReadyToGetOff(distance);
    final canRemind =
        !leave && _alarm.radius > LocationArrivedScreen.remindMetres;
    final bg = t.isDark ? t.hero : t.primary;

    return StatusBarStyle(
      lightIcons: true,
      child: Scaffold(
        backgroundColor: bg,
        body: Padding(
          // Design 70 28 40 with a 44 status bar.
          padding: EdgeInsets.fromLTRB(
            28,
            padding.top + 26,
            28,
            40 + padding.bottom,
          ),
          child: Column(
            children: [
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    const AppIcon('pin', size: 15, color: white),
                    Text(
                      l10n.locationAlarmAt(
                        LocaleFormats.formatTime(context, widget.at),
                      ),
                      style: ts(13, FontWeight.w700, white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Semantics(
                header: true,
                child: Text(
                  leave ? l10n.youveLeft : l10n.almostThere,
                  textAlign: TextAlign.center,
                  style: ts(40, FontWeight.w800, white, height: 1.1),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _alarm.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ts(20, FontWeight.w700, white),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                textAlign: TextAlign.center,
                style: ts(15, FontWeight.w400, AppColors.lightBlue),
              ),
              Expanded(
                child: Center(
                  child: _MiniMap(alarm: _alarm, background: bg),
                ),
              ),
              _PairOrStack(
                children: [
                  RingButton(
                    height: 56,
                    radius: 18,
                    color: white.withValues(alpha: .14),
                    icon: const AppIcon('nav', size: 19, color: white),
                    gap: 8,
                    label: l10n.openMap,
                    style: ts(16, FontWeight.w700, white),
                    onTap: _openMap,
                  ),
                  if (canRemind)
                    RingButton(
                      height: 56,
                      radius: 18,
                      color: white.withValues(alpha: .14),
                      icon: const AppIcon('snooze', size: 19, color: white),
                      gap: 6,
                      label: l10n.remindAtRadius(
                        LocaleFormats.distanceOf(
                          context,
                          LocationArrivedScreen.remindMetres.toDouble(),
                        ),
                      ),
                      style: ts(15, FontWeight.w700, white),
                      onTap: _remind,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              RingButton(
                height: 64,
                radius: 20,
                color: white,
                icon: AppIcon(
                  'check',
                  size: 22,
                  strokeWidth: 2.5,
                  color: t.primary,
                ),
                gap: 10,
                label: l10n.imHereStopAlarm,
                style: ts(18, FontWeight.w800, t.primary),
                onTap: _done,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Height 150, radius 24, white 20% border: tiles at 35% over the
/// background, a white ring, the white pin and you.
class _MiniMap extends ConsumerWidget {
  const _MiniMap({required this.alarm, required this.background});

  final LocationAlarm alarm;
  final Color background;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const white = Colors.white;
    final me = ref.watch(locationTrackerProvider.select((s) => s.fix?.point));
    final r = BorderRadius.circular(24);
    return Container(
      height: 150,
      decoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: white.withValues(alpha: .2)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: IgnorePointer(
          child: PlaceMap(
            center: alarm.point,
            zoom: zoomForRadius(alarm.latitude, alarm.radius, pixels: 52),
            tileOpacity: .35,
            background: Color.alphaBlend(
              white.withValues(alpha: .08),
              background,
            ),
            children: [
              RingLayer(
                rings: [
                  Ring(
                    alarm.point,
                    alarm.radius.toDouble(),
                    color: white,
                    fillOpacity: .12,
                    strokeOpacity: .6,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  if (me != null)
                    meMarker(
                      me,
                      color: white,
                      ring: white.withValues(alpha: 0),
                    ),
                  pinMarker(
                    alarm.point,
                    scale: .8,
                    color: white,
                    dot: background,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two buttons side by side; with large text (over 1.15x) they stack so
/// long labels still fit.
class _PairOrStack extends StatelessWidget {
  const _PairOrStack({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(10) > 11.5;
    if (large && children.length > 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: children,
      );
    }
    return Row(
      spacing: 12,
      children: [for (final c in children) Expanded(child: c)],
    );
  }
}
