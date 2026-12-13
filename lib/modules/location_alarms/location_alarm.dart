import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:latlong2/latlong.dart';

/// What kind of place it is: the icon and colour on cards and maps.
enum PlaceType {
  busStop('bus', Color(0xFF2563EB)),
  home('home', Color(0xFF22C55E)),
  work('briefcase', Color(0xFF8B5CF6)),
  station('train', Color(0xFF0EA5E9)),
  other('pin', Color(0xFFF97316));

  const PlaceType(this.icon, this.color);

  final String icon;
  final Color color;
}

/// Ring on the way in, or on the way out.
enum RingTrigger { arrive, leave }

/// After it rings: switch off, stay on for weekdays, or stay on.
enum RingRepeat { once, weekdays, everyTime }

/// A place that rings when you arrive within (or leave) [radius] metres.
@immutable
class LocationAlarm {
  const LocationAlarm({
    required this.id,
    required this.notificationId,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.radius = 300,
    this.enabled = true,
    this.lastRangAt,
    required this.createdAt,
    this.address = '',
    this.placeType = PlaceType.other,
    this.trigger = RingTrigger.arrive,
    this.repeat = RingRepeat.once,
    this.sound,
    this.vibrate = true,
    this.note = '',
    this.remindAt,
  });

  final String id;

  /// OS notification id (300 000 range); also the `alarm` plugin id.
  final int notificationId;
  final String name;
  final double latitude;
  final double longitude;

  /// Metres, [minRadius] to [maxRadius].
  final int radius;
  final bool enabled;

  /// When it last rang ("Rang today, 9:05 AM").
  final DateTime? lastRangAt;
  final DateTime createdAt;

  /// The rest of the address, under the name.
  final String address;
  final PlaceType placeType;
  final RingTrigger trigger;
  final RingRepeat repeat;

  /// Null: the app's default tone.
  final AlarmSound? sound;
  final bool vibrate;

  /// Shown on the ring screen and the list ("Reminder: take keys").
  final String note;

  /// "Remind at 100 m": ring once more within this many metres.
  final int? remindAt;

  static const minRadius = 100;
  static const maxRadius = 2000;

  /// The radius chips, in metres.
  static const radiusChoices = [100, 300, 500, 1000, 2000];

  /// After ringing, a repeating place waits this long before it can ring
  /// again.
  static const coolDown = Duration(minutes: 30);

  LatLng get point => LatLng(latitude, longitude);

  AlarmSound get soundOrDefault => sound ?? AlarmSound.initial;

  /// Being checked: on, or waiting for its "Remind at 100 m" ring.
  bool get watched => enabled || remindAt != null;

  /// On [day]: weekday places rest at the weekend.
  bool checksOn(DateTime day) =>
      repeat != RingRepeat.weekdays || day.weekday <= DateTime.friday;

  LocationAlarm copyWith({
    String? name,
    double? latitude,
    double? longitude,
    int? radius,
    bool? enabled,
    DateTime? lastRangAt,
    String? address,
    PlaceType? placeType,
    RingTrigger? trigger,
    RingRepeat? repeat,
    AlarmSound? Function()? sound,
    bool? vibrate,
    String? note,
    int? Function()? remindAt,
  }) => LocationAlarm(
    id: id,
    notificationId: notificationId,
    name: name ?? this.name,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    radius: radius ?? this.radius,
    enabled: enabled ?? this.enabled,
    lastRangAt: lastRangAt ?? this.lastRangAt,
    createdAt: createdAt,
    address: address ?? this.address,
    placeType: placeType ?? this.placeType,
    trigger: trigger ?? this.trigger,
    repeat: repeat ?? this.repeat,
    sound: sound != null ? sound() : this.sound,
    vibrate: vibrate ?? this.vibrate,
    note: note ?? this.note,
    remindAt: remindAt != null ? remindAt() : this.remindAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'notificationId': notificationId,
    'name': name,
    'lat': latitude,
    'lng': longitude,
    'radius': radius,
    'enabled': enabled,
    if (lastRangAt != null) 'lastRangAt': lastRangAt!.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'address': address,
    'placeType': placeType.name,
    'trigger': trigger.name,
    'repeat': repeat.name,
    if (sound != null) 'sound': soundToJson(sound!),
    'vibrate': vibrate,
    'note': note,
    'remindAt': ?remindAt,
  };

  /// Older saves have only id … createdAt: the rest take their defaults.
  factory LocationAlarm.fromJson(Map<String, dynamic> j) => LocationAlarm(
    id: j['id'] as String,
    notificationId: j['notificationId'] as int,
    name: j['name'] as String? ?? '',
    latitude: (j['lat'] as num).toDouble(),
    longitude: (j['lng'] as num).toDouble(),
    radius: j['radius'] as int? ?? 300,
    enabled: j['enabled'] as bool? ?? true,
    lastRangAt: j['lastRangAt'] == null
        ? null
        : DateTime.parse(j['lastRangAt'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
    address: j['address'] as String? ?? '',
    placeType: PlaceType.values.asNameMap()[j['placeType']] ?? PlaceType.other,
    trigger: RingTrigger.values.asNameMap()[j['trigger']] ?? RingTrigger.arrive,
    repeat: RingRepeat.values.asNameMap()[j['repeat']] ?? RingRepeat.once,
    sound: j['sound'] is Map<String, dynamic>
        ? soundFromJson(j['sound'] as Map<String, dynamic>)
        : null,
    vibrate: j['vibrate'] as bool? ?? true,
    note: j['note'] as String? ?? '',
    remindAt: j['remindAt'] as int?,
  );

  @override
  bool operator ==(Object other) =>
      other is LocationAlarm &&
      jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

Map<String, dynamic> soundToJson(AlarmSound s) => {
  'kind': s.kind.name,
  'toneId': ?s.toneId,
  'filePath': ?s.filePath,
  'fileName': ?s.fileName,
  'durationMs': ?s.durationMs,
  'startMs': s.startMs,
  'trimmedPath': ?s.trimmedPath,
  'volume': s.volume,
  'fadeIn': s.fadeIn,
};

AlarmSound soundFromJson(Map<String, dynamic> j) => AlarmSound(
  kind: AlarmSoundKind.values.asNameMap()[j['kind']] ?? AlarmSoundKind.tone,
  toneId: j['toneId'] as String?,
  filePath: j['filePath'] as String?,
  fileName: j['fileName'] as String?,
  durationMs: j['durationMs'] as int?,
  startMs: j['startMs'] as int? ?? 0,
  trimmedPath: j['trimmedPath'] as String?,
  volume: (j['volume'] as num?)?.toDouble() ?? 0.75,
  fadeIn: j['fadeIn'] as bool? ?? true,
);

/// Straight-line metres between two points.
double metresBetween(LatLng a, LatLng b) =>
    const Distance().as(LengthUnit.Meter, a, b);

/// The `distanceFilter` for the position stream: the further from the
/// nearest place, the fewer updates (battery). 200 m far away, 50 m under
/// 2 km, 10 m under 500 m.
int distanceFilterFor(double? nearestMetres) {
  if (nearestMetres == null || nearestMetres >= 2000) return 200;
  if (nearestMetres >= 500) return 50;
  return 10;
}

/// High accuracy only within 2 km of a place.
bool highAccuracyFor(double? nearestMetres) =>
    nearestMetres != null && nearestMetres < 2000;

/// One position fix.
@immutable
class GeoFix {
  const GeoFix(this.point, this.at, {this.speed});

  final LatLng point;
  final DateTime at;

  /// Metres per second, when the phone reports it.
  final double? speed;
}

/// Average speed over the last two minutes of [fixes] (oldest first), in
/// m/s: the reported speeds when there are any, else distance over time.
double? averageSpeed(List<GeoFix> fixes, DateTime now) {
  final recent = [
    for (final f in fixes)
      if (now.difference(f.at) <= const Duration(minutes: 2)) f,
  ];
  if (recent.isEmpty) return null;
  final reported = [
    for (final f in recent)
      if (f.speed != null && f.speed! >= 0) f.speed!,
  ];
  if (reported.isNotEmpty) {
    return reported.reduce((a, b) => a + b) / reported.length;
  }
  if (recent.length < 2) return null;
  var metres = 0.0;
  for (var i = 1; i < recent.length; i++) {
    metres += metresBetween(recent[i - 1].point, recent[i].point);
  }
  final seconds = recent.last.at.difference(recent.first.at).inMilliseconds;
  return seconds <= 0 ? null : metres / (seconds / 1000);
}

/// Minutes to cover [metres] at [speed], only when moving faster than
/// 1 m/s (walking pace or more).
int? etaMinutes(double metres, double? speed) {
  if (speed == null || speed <= 1) return null;
  return (metres / speed / 60).ceil().clamp(1, 24 * 60);
}
