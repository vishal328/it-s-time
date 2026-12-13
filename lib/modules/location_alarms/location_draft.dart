import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/location_alarms/geocoding_service.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:latlong2/latlong.dart';

/// The alarm being made (or edited), handed from Find the place to Confirm
/// to Details. Lives as long as the flow; every step listens to it.
class LocationDraft extends ChangeNotifier {
  LocationDraft({this.editing, PlaceType? type})
    : placeType = type ?? PlaceType.other,
      typePicked = type != null;

  /// Edit [alarm]: every field starts from it.
  factory LocationDraft.edit(LocationAlarm alarm) =>
      LocationDraft(editing: alarm, type: alarm.placeType)
        ..lat = alarm.latitude
        ..lon = alarm.longitude
        ..placeName = alarm.name
        ..address = alarm.address
        ..name = alarm.name
        ..nameTyped = true
        ..trigger = alarm.trigger
        ..radius = alarm.radius
        ..repeat = alarm.repeat
        ..sound = alarm.sound
        ..vibrate = alarm.vibrate
        ..note = alarm.note;

  /// The saved alarm when editing; null for a new one.
  final LocationAlarm? editing;

  /// The screen the flow started from: Save and Delete go back to it.
  Route<Object?>? origin;

  /// [origin] is the location alarm list.
  bool fromList = false;

  String? get editingId => editing?.id;
  bool get isEdit => editing != null;

  double? lat;
  double? lon;

  /// Found place: "Adajan Patiya bus stop" and the rest of the address.
  String placeName = '';
  String address = '';
  PlaceCategory category = PlaceCategory.pin;

  /// What the alarm is called (Details "Name"); starts as [placeName].
  String name = '';

  /// The name was typed: a new place no longer renames it.
  bool nameTyped = false;

  PlaceType placeType;

  /// Picked by hand (or by a Quick add chip): a place's category no
  /// longer changes it.
  bool typePicked;

  RingTrigger trigger = RingTrigger.arrive;
  int radius = 300;
  RingRepeat repeat = RingRepeat.once;
  AlarmSound? sound;
  bool vibrate = true;
  String note = '';

  LatLng? get point => lat == null || lon == null ? null : LatLng(lat!, lon!);

  /// A place was picked (search, current location or the map).
  void setPlace(PlaceResult place) {
    lat = place.lat;
    lon = place.lon;
    placeName = place.name;
    address = place.address;
    category = place.category;
    if (!typePicked) placeType = place.category.placeType;
    if (!nameTyped) name = place.name;
    notifyListeners();
  }

  /// The pin moved; the address follows once it's found.
  void moveTo(LatLng p, {bool clearAddress = true}) {
    lat = p.latitude;
    lon = p.longitude;
    if (clearAddress) {
      placeName = '';
      address = '';
    }
    notifyListeners();
  }

  void setName(String v) {
    name = v;
    nameTyped = true;
    notifyListeners();
  }

  void setType(PlaceType t) {
    placeType = t;
    typePicked = true;
    notifyListeners();
  }

  void setTrigger(RingTrigger t) {
    trigger = t;
    notifyListeners();
  }

  void setRadius(int r) {
    radius = r.clamp(LocationAlarm.minRadius, LocationAlarm.maxRadius);
    notifyListeners();
  }

  void setRepeat(RingRepeat r) {
    repeat = r;
    notifyListeners();
  }

  void setSound(AlarmSound s) {
    sound = s;
    notifyListeners();
  }

  void setVibrate(bool v) {
    vibrate = v;
    notifyListeners();
  }

  void setNote(String v) {
    note = v.trim();
    notifyListeners();
  }

  /// The confirmed place, for Recent.
  PlaceResult? get place => point == null
      ? null
      : PlaceResult(
          name: placeName.isEmpty ? name : placeName,
          address: address,
          lat: lat!,
          lon: lon!,
          category: category,
        );

  /// [base] (a new alarm from the repository, or [editing]) with this
  /// draft's values, switched on.
  LocationAlarm applyTo(LocationAlarm base) => base.copyWith(
    name: name.trim(),
    latitude: lat,
    longitude: lon,
    address: address,
    placeType: placeType,
    trigger: trigger,
    radius: radius,
    repeat: repeat,
    sound: () => sound,
    vibrate: vibrate,
    note: note,
    enabled: true,
    remindAt: () => null,
  );
}

/// The last 5 confirmed places, newest first (Find the place → Recent).
final recentPlacesProvider = NotifierProvider<RecentPlaces, List<PlaceResult>>(
  RecentPlaces.new,
);

class RecentPlaces extends Notifier<List<PlaceResult>> {
  static const key = 'location_recent';
  static const max = 5;

  @override
  List<PlaceResult> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(key);
    if (raw == null) return const [];
    try {
      return [
        for (final j in jsonDecode(raw) as List)
          PlaceResult.fromJson(j as Map<String, dynamic>),
      ];
    } on Object {
      return const [];
    }
  }

  Future<void> add(PlaceResult place) async {
    bool same(PlaceResult p) =>
        (p.lat - place.lat).abs() < 1e-5 && (p.lon - place.lon).abs() < 1e-5;
    state = [place, ...state.where((p) => !same(p))].take(max).toList();
    await ref
        .read(sharedPreferencesProvider)
        .setString(key, jsonEncode([for (final p in state) p.toJson()]));
  }
}
