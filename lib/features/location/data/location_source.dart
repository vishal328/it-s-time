// The phone's location, behind an interface so tests can fake it (D-02). Coarse accuracy only:
// Android asks for ACCESS_COARSE_LOCATION, iOS for reduced accuracy (Info.plist).
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';

enum LocationAccess { granted, denied, deniedForever, serviceOff }

abstract interface class LocationSource {
  /// The current permission, without asking.
  Future<LocationAccess> check();

  /// Shows the system prompt (only when not decided yet).
  Future<LocationAccess> request();

  /// A coarse fix, or null when none comes in time.
  Future<({double lat, double lng})?> coarsePosition();

  /// The city (or nearest named area) at [lat], [lng], in [lang], or null.
  Future<String?> cityAt(double lat, double lng, String lang);

  /// The app's settings page (permission refused for good) or the location switch (service off).
  Future<void> openSettings({required bool service});
}

class DeviceLocationSource implements LocationSource {
  const DeviceLocationSource();

  static LocationAccess _map(LocationPermission p) => switch (p) {
    LocationPermission.whileInUse || LocationPermission.always => LocationAccess.granted,
    LocationPermission.deniedForever => LocationAccess.deniedForever,
    _ => LocationAccess.denied,
  };

  @override
  Future<LocationAccess> check() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceOff;
    return _map(await Geolocator.checkPermission());
  }

  @override
  Future<LocationAccess> request() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceOff;
    return _map(await Geolocator.requestPermission());
  }

  @override
  Future<({double lat, double lng})?> coarsePosition() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 15)),
      );
      return (lat: p.latitude, lng: p.longitude);
    } on Object catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      return last == null ? null : (lat: last.latitude, lng: last.longitude);
    }
  }

  @override
  Future<String?> cityAt(double lat, double lng, String lang) async {
    final places = await geo.Geocoding().placemarkFromCoordinates(lat, lng, locale: Locale(lang));
    for (final p in places) {
      for (final name in [p.locality, p.subAdministrativeArea, p.administrativeArea]) {
        if (name != null && name.trim().isNotEmpty) return name.trim();
      }
    }
    return null;
  }

  @override
  Future<void> openSettings({required bool service}) async {
    service ? await Geolocator.openLocationSettings() : await Geolocator.openAppSettings();
  }
}

final locationSourceProvider = Provider<LocationSource>((_) => const DeviceLocationSource());
