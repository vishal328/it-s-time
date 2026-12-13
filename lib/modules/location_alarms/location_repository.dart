import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/utils/safe_json.dart';
import 'package:its_time/services/telemetry/analytics.dart';

final locationAlarmsProvider =
    NotifierProvider<LocationAlarmRepository, List<LocationAlarm>>(
      LocationAlarmRepository.new,
    );

/// Location alarms, saved as JSON in prefs.
class LocationAlarmRepository extends Notifier<List<LocationAlarm>> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  List<LocationAlarm> build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(AppPrefKeys.locationAlarms);
    if (raw == null) return const [];
    return decodeList(raw, LocationAlarm.fromJson);
  }

  LocationAlarm? byId(String id) {
    for (final a in state) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// A new alarm at [point], 300 m, on.
  LocationAlarm draft(LatLng point) {
    final now = AppUtils.now();
    return LocationAlarm(
      id: 'loc${now.microsecondsSinceEpoch}',
      notificationId: NotificationIds.nextLocationAlarmId(
        state.map((a) => a.notificationId),
      ),
      name: '',
      latitude: point.latitude,
      longitude: point.longitude,
      createdAt: now,
    );
  }

  Future<void> save(LocationAlarm alarm) async {
    final i = state.indexWhere((a) => a.id == alarm.id);
    if (i < 0 && !_restoring) Analytics.locationAlarmCreated(alarm);
    state = i < 0
        ? [...state, alarm]
        : [...state.sublist(0, i), alarm, ...state.sublist(i + 1)];
    await _persist();
  }

  Future<void> delete(String id) async {
    final alarm = byId(id);
    if (alarm != null) Analytics.locationAlarmDeleted();
    state = [...state.where((a) => a.id != id)];
    await _persist();
    if (alarm != null) await ref.read(locationRingerProvider).stop(alarm);
  }

  /// Undo for delete.
  Future<void> restore(LocationAlarm alarm) async {
    _restoring = true;
    try {
      await save(alarm);
    } finally {
      _restoring = false;
    }
  }

  bool _restoring = false;

  Future<void> setEnabled(String id, bool enabled) async {
    final a = byId(id);
    if (a == null || a.enabled == enabled) return;
    Analytics.locationAlarmToggled(on: enabled);
    await save(a.copyWith(enabled: enabled));
  }

  /// It rang: remember when, then the repeat rule. Once switches off;
  /// weekdays and every time stay on. A "Remind at 100 m" ring only
  /// clears itself.
  Future<void> markRang(String id, DateTime at) async {
    final a = byId(id);
    if (a == null) return;
    Analytics.locationAlarmRang(a);
    await save(
      a.copyWith(
        enabled: a.remindAt != null ? a.enabled : a.repeat != RingRepeat.once,
        lastRangAt: at,
        remindAt: () => null,
      ),
    );
  }

  /// "Remind at 100 m": ring once more within [metres].
  Future<void> remindAt(String id, int metres) async {
    final a = byId(id);
    if (a == null) return;
    await save(a.copyWith(remindAt: () => metres));
  }

  Future<void> _persist() => _prefs.setString(
    AppPrefKeys.locationAlarms,
    jsonEncode([for (final a in state) a.toJson()]),
  );
}

/// Places being checked: switched on, or waiting for "Remind at 100 m".
final activeLocationAlarmsProvider = Provider<List<LocationAlarm>>(
  (ref) => [
    for (final a in ref.watch(locationAlarmsProvider))
      if (a.watched) a,
  ],
);

/// Whether [alarm] rings at this [fix]: [wasInside] is where the last fix
/// was (null before the first one). Arrive rings on the way in, leave on
/// the way out; a repeating place waits [LocationAlarm.coolDown] after
/// ringing, and a weekday one rests at the weekend. "Remind at" rings as
/// soon as you're within it.
bool shouldRing(
  LocationAlarm alarm, {
  required double metres,
  required bool? wasInside,
  required DateTime now,
}) {
  final remind = alarm.remindAt;
  if (remind != null) return metres <= remind;
  if (!alarm.enabled || !alarm.checksOn(now)) return false;
  final inside = metres <= alarm.radius;
  final crossed = switch (alarm.trigger) {
    RingTrigger.arrive => inside && wasInside != true,
    RingTrigger.leave => !inside && wasInside == true,
  };
  if (!crossed) return false;
  final last = alarm.lastRangAt;
  if (alarm.repeat != RingRepeat.once &&
      last != null &&
      now.difference(last) < LocationAlarm.coolDown) {
    return false;
  }
  return true;
}

/// An alarm that just rang.
@immutable
class LocationArrival {
  const LocationArrival(this.alarm, this.at);

  final LocationAlarm alarm;
  final DateTime at;
}

@immutable
class TrackingState {
  const TrackingState({
    this.fix,
    this.speed,
    this.arrival,
    this.startMetres = const {},
  });

  /// Latest position while watching; null before the first fix.
  final GeoFix? fix;

  /// Average speed over the last two minutes (m/s).
  final double? speed;

  /// The last alarm that rang, for the arrival screen.
  final LocationArrival? arrival;

  /// How far each place was at the first fix: where the progress bar
  /// starts.
  final Map<String, double> startMetres;

  /// 0 at the first fix, 1 at the ring circle.
  double progressTo(LocationAlarm alarm) {
    final d = distanceTo(alarm);
    final start = startMetres[alarm.id];
    if (d == null || start == null) return 0;
    final span = start - alarm.radius;
    if (span <= 0) return 1;
    return (1 - (d - alarm.radius) / span).clamp(0.0, 1.0);
  }

  /// The place you're on the way to: the nearest arrive place being
  /// checked today, once there's a fix.
  (LocationAlarm, double)? tracked(List<LocationAlarm> alarms, DateTime now) {
    final on = [
      for (final a in alarms)
        if (a.enabled && a.trigger == RingTrigger.arrive && a.checksOn(now)) a,
    ];
    return nearest(on);
  }

  /// Metres from the latest fix to [alarm], if there is a fix.
  double? distanceTo(LocationAlarm alarm) =>
      fix == null ? null : metresBetween(fix!.point, alarm.point);

  /// The closest of [alarms] and how far it is.
  (LocationAlarm, double)? nearest(List<LocationAlarm> alarms) {
    if (fix == null) return null;
    (LocationAlarm, double)? best;
    for (final a in alarms) {
      final d = metresBetween(fix!.point, a.point);
      if (best == null || d < best.$2) best = (a, d);
    }
    return best;
  }
}

final locationTrackerProvider =
    NotifierProvider<LocationTracker, TrackingState>(LocationTracker.new);

/// Watches the position while at least one place is on and rings a place
/// as you arrive at (or leave) it, see [shouldRing]. The update rate
/// follows the distance to the nearest place (see [distanceFilterFor]).
class LocationTracker extends Notifier<TrackingState> {
  StreamSubscription<GeoFix>? _sub;
  (int, bool)? _settings;
  final _fixes = <GeoFix>[];
  final _inside = <String, bool>{};
  bool _ready = false;

  @override
  TrackingState build() {
    ref.onDispose(_stop);
    ref.listen(activeLocationAlarmsProvider, (_, on) => _sync(on));
    scheduleMicrotask(() {
      _ready = true;
      _sync(ref.read(activeLocationAlarmsProvider));
    });
    return const TrackingState();
  }

  /// Try again, e.g. after location was allowed.
  void refresh() {
    _stop();
    _sync(ref.read(activeLocationAlarmsProvider));
  }

  Future<void> _sync(List<LocationAlarm> on) async {
    if (!_ready) return;
    if (on.isEmpty) {
      _stop();
      _fixes.clear();
      _inside.clear();
      state = TrackingState(arrival: state.arrival);
      return;
    }
    final nearest = state.nearest(on)?.$2;
    final settings = (distanceFilterFor(nearest), highAccuracyFor(nearest));
    if (_sub != null && settings == _settings) return;
    final source = ref.read(locationSourceProvider);
    if (await source.access() == LocationAccess.denied) return;
    if (!ref.mounted) return;
    _stop();
    _settings = settings;
    final texts = ref.read(notificationTextsProvider);
    _sub = source
        .watch(
          distanceFilter: settings.$1,
          high: settings.$2,
          notificationTitle: texts.l10n.watchingLocation,
          notificationText: texts.l10n.locationAlarmOnNotif,
        )
        .listen(_onFix, onError: (Object e) => debugPrint('Location: $e'));
  }

  void _stop() {
    _sub?.cancel();
    _sub = null;
    _settings = null;
  }

  Future<void> _onFix(GeoFix fix) async {
    final now = AppUtils.now();
    _fixes
      ..add(fix)
      ..removeWhere((f) => now.difference(f.at) > const Duration(minutes: 2));
    LocationArrival? arrival;
    final on = ref.read(activeLocationAlarmsProvider);
    final start = {...state.startMetres};
    for (final a in on) {
      final d = metresBetween(fix.point, a.point);
      start.putIfAbsent(a.id, () => d);
      final ring =
          arrival == null &&
          shouldRing(a, metres: d, wasInside: _inside[a.id], now: now);
      _inside[a.id] = d <= (a.remindAt ?? a.radius);
      if (ring) arrival = LocationArrival(a, now);
    }
    start.removeWhere((id, _) => !on.any((a) => a.id == id));
    state = TrackingState(
      fix: fix,
      speed: averageSpeed(_fixes, now),
      arrival: arrival ?? state.arrival,
      startMetres: start,
    );
    if (arrival != null) {
      final a = arrival.alarm;
      final l10n = ref.read(notificationTextsProvider).l10n;
      await ref.read(locationAlarmsProvider.notifier).markRang(a.id, now);
      await ref
          .read(locationRingerProvider)
          .ring(
            a,
            a.trigger == RingTrigger.leave ? l10n.youveLeft : l10n.almostThere,
            a.note.isNotEmpty ? '${a.name} · ${a.note}' : a.name,
          );
    } else {
      // Closer or further: maybe a different update rate.
      await _sync(on);
    }
  }
}
