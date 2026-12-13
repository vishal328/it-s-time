import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:its_time/common/custom_pointer/dashed_rrect_painter.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/common/widgets/planner_ui.dart'
    show SwipeDeleteBackground;
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_details_screen.dart'
    show locationAccessProvider;
import 'package:its_time/modules/location_alarms/location_flow.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/location_alarms/widgets/map_widgets.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

/// Design "LocationList": the Live card while a place is tracked, your
/// places, and Quick add. No tab bar (the design has none).
class LocationListScreen extends ConsumerStatefulWidget {
  const LocationListScreen({super.key});

  @override
  ConsumerState<LocationListScreen> createState() => _LocationListScreenState();
}

class _LocationListScreenState extends ConsumerState<LocationListScreen> {
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    // Back from the phone's Settings: location may be allowed now.
    _life = AppLifecycleListener(
      onResume: () => ref.invalidate(locationAccessProvider),
    );
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  void _delete(LocationAlarm alarm) {
    final repo = ref.read(locationAlarmsProvider.notifier);
    repo.delete(alarm.id);
    final l10n = context.l10n;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.locationAlarmDeleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => repo.restore(alarm),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final alarms = ref.watch(locationAlarmsProvider);
    final tracking = ref.watch(locationTrackerProvider);
    final denied =
        ref.watch(locationAccessProvider).value == LocationAccess.denied;
    final on = alarms.where((a) => a.enabled).length;
    final now = AppUtils.now();
    final tracked = tracking.tracked(alarms, now);

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: l10n.locationAlarms,
              subtitle: l10n.onOffCount(on, alarms.length - on),
              onBack: () => Navigator.of(context).pop(),
              trailing: HeaderIconButton(
                icon: 'plus',
                label: l10n.addLocationAlarm,
                primary: true,
                onTap: () => LocationFlow.start(context),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  if (tracked != null) ...[
                    LiveCard(
                      alarm: tracked.$1,
                      tracking: tracking,
                      onTap: () => LocationFlow.track(context, tracked.$1),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (alarms.isEmpty)
                    const _TipCard()
                  else ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                l10n.yourPlaces,
                                style: ts(17, FontWeight.w800, t.text),
                              ),
                            ),
                          ),
                          Text(
                            '${alarms.length}',
                            style: ts(13, FontWeight.w700, t.muted),
                          ),
                        ],
                      ),
                    ),
                    for (final a in alarms) ...[
                      const SizedBox(height: 10),
                      Dismissible(
                        key: ValueKey(a.id),
                        direction: DismissDirection.endToStart,
                        background: SwipeDeleteBackground(label: l10n.delete),
                        onDismissed: (_) => _delete(a),
                        child: PlaceCard(
                          alarm: a,
                          now: now,
                          trackingNow: tracked?.$1.id == a.id,
                          needsAccess: denied && a.enabled,
                          onTap: () => LocationFlow.edit(context, a),
                          onToggle: (v) => ref
                              .read(locationAlarmsProvider.notifier)
                              .setEnabled(a.id, v),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      l10n.quickAdd,
                      style: ts(13, FontWeight.w800, t.muted),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(
                      spacing: 8,
                      children: [
                        for (final (type, label) in [
                          (PlaceType.home, l10n.home),
                          (PlaceType.work, l10n.placeWork),
                          (PlaceType.busStop, l10n.placeBusStop),
                          (PlaceType.station, l10n.placeStation),
                        ])
                          _QuickChip(
                            icon: type.icon,
                            label: label,
                            onTap: () =>
                                LocationFlow.start(context, type: type),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live card: a 150 map strip (route, ring, you and the pin) with the
/// "Live" pill, then "On the way to", the distance, progress and when it
/// rings.
class LiveCard extends StatelessWidget {
  const LiveCard({
    super.key,
    required this.alarm,
    required this.tracking,
    required this.onTap,
  });

  final LocationAlarm alarm;
  final TrackingState tracking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final me = tracking.fix?.point;
    final metres = tracking.distanceTo(alarm);
    final eta = metres == null ? null : etaMinutes(metres, tracking.speed);
    final radius = LocaleFormats.distanceOf(context, alarm.radius.toDouble());
    final distance = metres == null
        ? '—'
        : LocaleFormats.distanceOf(context, metres);
    final r = BorderRadius.circular(24);
    return Semantics(
      button: true,
      label: [
        l10n.live,
        l10n.onTheWayTo,
        alarm.name,
        distance,
        if (eta != null) l10n.aboutMinutes(eta),
        l10n.ringsAtRelax(radius),
      ].join(', '),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(borderRadius: r, boxShadow: t.cardShadow),
        child: Material(
          color: t.surface,
          shape: RoundedRectangleBorder(
            borderRadius: r,
            side: BorderSide(color: t.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 150,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: PlaceMap(
                            center: alarm.point,
                            zoom: zoomForRadius(
                              alarm.latitude,
                              alarm.radius,
                              pixels: 34,
                            ),
                            fit: me == null
                                ? null
                                : CameraFit.coordinates(
                                    coordinates: [me, alarm.point],
                                    padding: const EdgeInsets.fromLTRB(
                                      40,
                                      50,
                                      40,
                                      28,
                                    ),
                                    maxZoom: 16,
                                  ),
                            children: [
                              RingLayer(
                                rings: [
                                  Ring(alarm.point, alarm.radius.toDouble()),
                                ],
                              ),
                              if (me != null)
                                routeLayer(context, me, alarm.point),
                              MarkerLayer(
                                markers: [
                                  if (me != null) meMarker(me),
                                  pinMarker(alarm.point, scale: .8),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Container(
                          height: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x260F172A),
                                offset: Offset(0, 4),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 7,
                            children: [
                              const LiveDot(),
                              Text(
                                l10n.live,
                                style: ts(12, FontWeight.w800, liveGreen),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 10,
                        children: [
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
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                distance,
                                style: ts(
                                  28,
                                  FontWeight.w800,
                                  t.tintText,
                                  height: 1,
                                ),
                              ),
                              if (eta != null)
                                Text(
                                  l10n.aboutMinutes(eta),
                                  style: ts(12, FontWeight.w400, t.muted),
                                ),
                            ],
                          ),
                        ],
                      ),
                      TripProgress(value: tracking.progressTo(alarm)),
                      Row(
                        spacing: 6,
                        children: [
                          AppIcon('bell', size: 15, color: t.tintText),
                          Expanded(
                            child: Text(
                              l10n.ringsAtRelax(radius),
                              style: ts(13, FontWeight.w400, t.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "On arrival · within 300 m", "When I leave · within 200 m" or
/// "On arrival · Mon to Fri".
String placeSubtitle(BuildContext context, LocationAlarm a) {
  final l10n = context.l10n;
  final leave = a.trigger == RingTrigger.leave;
  if (a.repeat == RingRepeat.weekdays) {
    return leave ? l10n.whenLeaveWeekdays : l10n.onArrivalWeekdays;
  }
  final radius = LocaleFormats.distanceOf(context, a.radius.toDouble());
  return leave ? l10n.whenLeaveWithin(radius) : l10n.onArrivalWithin(radius);
}

/// "Rang today, 9:05 AM" or "Rang Mon, 9:05 AM".
String rangText(BuildContext context, DateTime rang, DateTime now) {
  final l10n = context.l10n;
  final time = LocaleFormats.formatTime(context, rang);
  if (DateUtils.isSameDay(rang, now)) return l10n.rangToday(time);
  final day = DateFormat.E(Localizations.localeOf(context).toLanguageTag())
      .format(rang);
  return l10n.rangOnDay(day, time);
}

/// Place card: map thumbnail with the type badge, name, subtitle, status
/// pill and switch.
class PlaceCard extends StatelessWidget {
  const PlaceCard({
    super.key,
    required this.alarm,
    required this.now,
    required this.onTap,
    required this.onToggle,
    this.trackingNow = false,
    this.needsAccess = false,
  });

  final LocationAlarm alarm;
  final DateTime now;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final bool trackingNow;
  final bool needsAccess;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final on = alarm.enabled;
    final rang = alarm.lastRangAt;
    final pill = switch (alarm) {
      _ when on && needsAccess => StatusPill(
        icon: 'info',
        label: l10n.needsLocationAccess,
        background: t.dangerTint,
        color: t.danger,
        onTap: openAppSettings,
      ),
      _ when on && trackingNow => StatusPill(
        icon: 'locate',
        label: l10n.trackingNow,
        background: liveGreen.withValues(alpha: .14),
        color: liveGreen,
      ),
      LocationAlarm(repeat: RingRepeat.weekdays) => StatusPill(
        icon: 'repeat',
        label: l10n.everyWeekday,
        background: t.tint,
        color: t.tintText,
      ),
      LocationAlarm(note: final n) when n.isNotEmpty => StatusPill(
        icon: 'bell',
        label: l10n.reminderNote(n),
        background: t.tint,
        color: t.tintText,
      ),
      _ when rang != null => StatusPill(
        icon: 'check',
        label: rangText(context, rang, now),
        background: t.surface2,
        color: t.muted,
      ),
      _ => null,
    };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        child: Row(
          spacing: 12,
          children: [
            PlaceThumbnail(alarm: alarm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    alarm.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(16, FontWeight.w700, on ? t.text : t.muted),
                  ),
                  Text(
                    placeSubtitle(context, alarm),
                    style: ts(12, FontWeight.w400, t.muted),
                  ),
                  ?pill,
                ],
              ),
            ),
            AppSwitch(value: on, onChanged: onToggle, label: alarm.name),
          ],
        ),
      ),
    );
  }
}

/// Height 26, radius 13, padding 0 9: icon 13 and 12/800. Hugs its text.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.color,
    this.onTap,
  });

  final String icon;
  final String label;
  final Color background;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          AppIcon(icon, size: 13, color: color),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(12, FontWeight.w800, color),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      child: GestureDetector(onTap: onTap, child: pill),
    );
  }
}

/// 64 × 64, radius 16: Standard map at zoom 15, the ring and a 10 dot,
/// with the type badge. Off: grey and 60%.
class PlaceThumbnail extends StatelessWidget {
  const PlaceThumbnail({super.key, required this.alarm});

  final LocationAlarm alarm;

  static const _grey = ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget thumb = SizedBox.square(
      dimension: 64,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: PlaceMap(
                  center: alarm.point,
                  zoom: 15,
                  children: [
                    RingLayer(
                      rings: [Ring(alarm.point, alarm.radius.toDouble())],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: alarm.point,
                          width: 10,
                          height: 10,
                          child: Container(
                            decoration: BoxDecoration(
                              color: t.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 4,
              bottom: 4,
              child: TypeTile(
                type: alarm.placeType,
                size: 24,
                radius: 8,
                iconSize: 14,
                icon: alarm.trigger == RingTrigger.leave ? 'logout' : null,
              ),
            ),
          ],
        ),
      ),
    );
    if (!alarm.enabled) {
      thumb = Opacity(
        opacity: .6,
        child: ColorFiltered(colorFilter: _grey, child: thumb),
      );
    }
    return ExcludeSemantics(child: thumb);
  }
}

/// Quick add chip: height 40, radius 20, icon 18 tintText and 14/700.
class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: t.border),
    );
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: t.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                AppIcon(icon, size: 18, color: t.tintText),
                Text(label, style: ts(14, FontWeight.w700, t.text)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// No places yet: dashed card with `info` 22 and the tip.
class _TipCard extends StatelessWidget {
  const _TipCard();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: t.cardShadow,
      ),
      child: CustomPaint(
        painter: DashedRRectPainter(
          color: t.border,
          radius: 20,
          strokeWidth: 1,
          dash: 3,
          gap: 3,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              AppIcon('info', size: 22, color: t.tintText),
              Expanded(
                child: Text(
                  context.l10n.locationTip,
                  style: ts(14, FontWeight.w400, t.muted, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
