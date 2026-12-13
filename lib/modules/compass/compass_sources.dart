import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

/// One reading from the compass sensor.
@immutable
class CompassReading {
  const CompassReading({this.heading, this.accuracy});

  /// Degrees from magnetic north, 0–360. Null when the sensor can't tell.
  final double? heading;

  /// Android: degrees of error. iOS reports none (null).
  final double? accuracy;
}

/// Compass readings, or null when the phone has no compass sensor.
final compassStreamProvider = Provider<Stream<CompassReading>?>((ref) {
  final events = FlutterCompass.events;
  return events?.map(
    (e) => CompassReading(heading: e.heading, accuracy: e.accuracy),
  );
});

@immutable
class LatLng {
  const LatLng(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

/// Location for the "Location" card.
abstract class CompassLocation {
  Future<bool> hasPermission();

  /// Asks for "while in use"; true when granted.
  Future<bool> requestPermission();

  Future<LatLng?> lastKnown();

  Future<LatLng?> current();
}

class _DeviceLocation implements CompassLocation {
  @override
  Future<bool> hasPermission() => Permission.locationWhenInUse.isGranted;

  @override
  Future<bool> requestPermission() async =>
      (await Permission.locationWhenInUse.request()).isGranted;

  @override
  Future<LatLng?> lastKnown() async {
    final p = await Geolocator.getLastKnownPosition();
    return p == null ? null : LatLng(p.latitude, p.longitude);
  }

  @override
  Future<LatLng?> current() async {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
      ),
    );
    return LatLng(p.latitude, p.longitude);
  }
}

final compassLocationProvider = Provider<CompassLocation>(
  (ref) => _DeviceLocation(),
);
