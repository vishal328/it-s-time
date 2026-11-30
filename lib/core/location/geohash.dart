// Geohash (base 32) for coarse location (D-02). The app sends only 5 characters (a cell of about
// 4.9 x 4.9 km), so the server never learns more than that.

const _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

/// The precision Nearby uses. Never send more.
const nearbyGeohashLength = 5;

/// The geohash of [lat], [lng] with [length] characters.
String geohashEncode(double lat, double lng, {int length = nearbyGeohashLength}) {
  if (lat.isNaN || lng.isNaN || lat < -90 || lat > 90 || lng < -180 || lng > 180) {
    throw ArgumentError('Not a coordinate: $lat, $lng');
  }
  var latMin = -90.0, latMax = 90.0, lngMin = -180.0, lngMax = 180.0;
  final out = StringBuffer();
  var bits = 0, value = 0;
  var even = true;
  while (out.length < length) {
    if (even) {
      final mid = (lngMin + lngMax) / 2;
      if (lng >= mid) {
        value = value * 2 + 1;
        lngMin = mid;
      } else {
        value *= 2;
        lngMax = mid;
      }
    } else {
      final mid = (latMin + latMax) / 2;
      if (lat >= mid) {
        value = value * 2 + 1;
        latMin = mid;
      } else {
        value *= 2;
        latMax = mid;
      }
    }
    even = !even;
    if (++bits == 5) {
      out.write(_base32[value]);
      bits = 0;
      value = 0;
    }
  }
  return out.toString();
}

/// The centre of the [hash] cell: what the app looks up a city name for, instead of the exact spot.
({double lat, double lng}) geohashCenter(String hash) {
  var latMin = -90.0, latMax = 90.0, lngMin = -180.0, lngMax = 180.0;
  var even = true;
  for (final ch in hash.split('')) {
    final v = _base32.indexOf(ch);
    if (v < 0) throw ArgumentError('Not a geohash: $hash');
    for (var bit = 4; bit >= 0; bit--) {
      final on = (v >> bit) & 1 == 1;
      if (even) {
        final mid = (lngMin + lngMax) / 2;
        on ? lngMin = mid : lngMax = mid;
      } else {
        final mid = (latMin + latMax) / 2;
        on ? latMin = mid : latMax = mid;
      }
      even = !even;
    }
  }
  return (lat: (latMin + latMax) / 2, lng: (lngMin + lngMax) / 2);
}
