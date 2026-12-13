import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/geocoding_service.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/location_alarms/map_config.dart';
import 'package:latlong2/latlong.dart';

/// Saturday 5 December, 10:00 (after "Rang today, 9:05 AM").
final locationNow = DateTime(2026, 12, 5, 10);

const homePoint = LatLng(21.1959, 72.7933);

/// 4.2 km due south of Home stop.
const farPoint = LatLng(21.1582, 72.7933);

/// The design's four places: Home stop (bus stop, on), Office (work,
/// every weekday, on), Leaving home (leave, with a note, off) and the
/// station (off, rang today at 9:05).
final sampleLocationAlarms = [
  LocationAlarm(
    id: 'home',
    notificationId: 300000,
    name: 'Home stop, Adajan',
    latitude: homePoint.latitude,
    longitude: homePoint.longitude,
    address: 'Hazira Road, Adajan, Surat 395009',
    placeType: PlaceType.busStop,
    note: 'Get off at the 2nd stop',
    createdAt: DateTime(2026, 11, 1),
  ),
  LocationAlarm(
    id: 'office',
    notificationId: 300001,
    name: 'Office, Ring Road',
    latitude: 21.1860,
    longitude: 72.8250,
    radius: 500,
    placeType: PlaceType.work,
    repeat: RingRepeat.weekdays,
    createdAt: DateTime(2026, 11, 2),
  ),
  LocationAlarm(
    id: 'leaving',
    notificationId: 300003,
    name: 'Leaving home',
    latitude: 21.1990,
    longitude: 72.7900,
    radius: 200,
    enabled: false,
    trigger: RingTrigger.leave,
    note: 'take keys',
    createdAt: DateTime(2026, 11, 4),
  ),
  LocationAlarm(
    id: 'station',
    notificationId: 300002,
    name: 'Surat railway station',
    latitude: 21.2049,
    longitude: 72.8411,
    radius: 1000,
    enabled: false,
    placeType: PlaceType.station,
    lastRangAt: DateTime(2026, 12, 5, 9, 5),
    createdAt: DateTime(2026, 11, 3),
  ),
];

Map<String, Object> locationPrefs([List<LocationAlarm>? alarms]) => {
  'locale': 'en',
  'location_alarms': jsonEncode([
    for (final a in alarms ?? sampleLocationAlarms) a.toJson(),
  ]),
};

/// Position stream you push fixes into. A new listener first gets the
/// latest fix ([initial] before any push), like the phone's first fix.
class FakeLocationSource implements LocationSource {
  FakeLocationSource({
    this.accessNow = LocationAccess.always,
    this.initial,
    this.here,
    this.grantOnRequest = LocationAccess.always,
  });

  LocationAccess accessNow;
  final LocationAccess grantOnRequest;
  GeoFix? initial;
  LatLng? here;
  final watches = <(int, bool)>[];
  final requests = <String>[];
  StreamController<GeoFix>? _c;

  GeoFix? _last;

  void push(GeoFix fix) {
    _last = fix;
    _c?.add(fix);
  }

  bool get watching => _c != null && !_c!.isClosed && _c!.hasListener;

  @override
  Future<LocationAccess> access() async => accessNow;

  @override
  Future<LocationAccess> requestWhenInUse() async {
    requests.add('whenInUse');
    if (accessNow == LocationAccess.denied) {
      accessNow = grantOnRequest == LocationAccess.always
          ? LocationAccess.whenInUse
          : grantOnRequest;
    }
    return accessNow;
  }

  @override
  Future<LocationAccess> requestAlways() async {
    requests.add('always');
    accessNow = grantOnRequest;
    return accessNow;
  }

  int notificationRequests = 0;

  @override
  Future<void> requestNotifications() async => notificationRequests++;

  @override
  Future<LatLng?> lastKnown() async => here;

  @override
  Future<LatLng?> current() async => here;

  @override
  Stream<GeoFix> watch({
    required int distanceFilter,
    required bool high,
    required String notificationTitle,
    required String notificationText,
  }) {
    watches.add((distanceFilter, high));
    late final StreamController<GeoFix> c;
    c = StreamController<GeoFix>(
      onListen: () {
        final first = _last ?? initial;
        if (first != null) c.add(first);
      },
    );
    _c = c;
    return c.stream;
  }
}

/// Search results from [results], the address from [here]; [offline]
/// throws like a phone without signal.
class FakeGeocoding implements GeocodingService {
  FakeGeocoding({this.results = const [], this.here, this.offline = false});

  List<PlaceResult> results;
  PlaceResult? here;
  bool offline;
  final queries = <String>[];
  final reversed = <LatLng>[];

  @override
  Future<List<PlaceResult>> search(
    String query, {
    required String language,
    LatLng? near,
    Future<void>? cancel,
  }) async {
    queries.add(query);
    if (offline) throw const GeocodingException('offline');
    return [for (final r in results) r.withDistanceFrom(near)];
  }

  @override
  Future<PlaceResult?> reverse(LatLng point, {required String language}) async {
    reversed.add(point);
    if (offline) throw const GeocodingException('offline');
    return here;
  }
}

/// "Adajan Patiya bus stop", as Nominatim finds it.
const adajanStop = PlaceResult(
  name: 'Adajan Patiya bus stop',
  address: 'Adajan Patiya, Hazira Road, Adajan, Surat, Gujarat 395009',
  lat: 21.1959,
  lon: 72.7933,
  category: PlaceCategory.bus,
);

class FakeRinger implements LocationRinger {
  final rang = <String>[];
  final stopped = <String>[];

  @override
  Future<void> ring(LocationAlarm alarm, String title, String body) async =>
      rang.add(alarm.id);

  @override
  Future<void> stop(LocationAlarm alarm) async => stopped.add(alarm.id);
}

/// Fakes for location, places, ringing and blank map tiles.
List<Override> locationOverrides({
  FakeLocationSource? source,
  FakeGeocoding? geocoding,
  FakeRinger? ringer,
}) => [
  locationSourceProvider.overrideWithValue(
    source ?? FakeLocationSource(initial: GeoFix(farPoint, locationNow)),
  ),
  geocodingServiceProvider.overrideWithValue(
    geocoding ?? FakeGeocoding(here: adajanStop),
  ),
  locationRingerProvider.overrideWithValue(ringer ?? FakeRinger()),
  mapTilesProvider.overrideWithValue((_) => const SizedBox.shrink()),
];

/// [child] with animations off (the pulses stand still for goldens).
Widget stillAnimations(Widget child) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child,
  ),
);
