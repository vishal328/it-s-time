// Shares the coarse location for Nearby (D-02): asks the system (coarse only), rounds to a
// 5-character geohash on the phone, names the city from the cell's centre (never the exact spot)
// and sends both with PUT /me/location. Coordinates are never stored or sent.
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/location/geohash.dart';
import '../../profile/data/me_controller.dart';
import 'location_source.dart';

enum NearbyOutcome {
  /// Shared: Nearby can be used.
  on,

  /// The person said no to the system prompt.
  refused,

  /// Refused for good: only Settings can change it.
  blocked,

  /// Location is switched off on the phone.
  serviceOff,

  /// No fix, or the server could not be reached.
  failed,
}

class NearbyLocation {
  NearbyLocation(this.ref);
  final Ref ref;

  LocationSource get _source => ref.read(locationSourceProvider);

  Future<LocationAccess> access() => _source.check();

  /// Asks (if needed), then shares the location. Call only after the explanation was shown.
  Future<NearbyOutcome> share({required String lang}) async {
    var access = await _source.check();
    if (access == LocationAccess.denied) access = await _source.request();
    switch (access) {
      case LocationAccess.denied:
        return NearbyOutcome.refused;
      case LocationAccess.deniedForever:
        return NearbyOutcome.blocked;
      case LocationAccess.serviceOff:
        return NearbyOutcome.serviceOff;
      case LocationAccess.granted:
        break;
    }
    final pos = await _source.coarsePosition();
    if (pos == null) return NearbyOutcome.failed;
    final hash = geohashEncode(pos.lat, pos.lng);
    final center = geohashCenter(hash);
    String? city;
    try {
      city = await _source.cityAt(center.lat, center.lng, lang);
    } on Object catch (_) {
      // No city name is fine: Nearby works on the geohash.
    }
    if (city != null && city.length > 80) city = city.substring(0, 80);
    try {
      final res = await ref
          .read(apiProvider)
          .profile
          .setMyLocation(
            body: MyLocationBody(geohash: hash, city: city),
          );
      await ref.read(meProvider.notifier).applyServer(res.data!);
      return NearbyOutcome.on;
    } on DioException catch (_) {
      return NearbyOutcome.failed;
    }
  }

  /// Stops sharing (back to Worldwide). False when the server could not be reached.
  Future<bool> stop() async {
    try {
      final res = await ref.read(apiProvider).profile.clearMyLocation();
      await ref.read(meProvider.notifier).applyServer(res.data!);
      return true;
    } on DioException catch (_) {
      return false;
    }
  }

  Future<void> openSettings({required bool service}) => _source.openSettings(service: service);
}

final nearbyLocationProvider = Provider<NearbyLocation>(NearbyLocation.new);
