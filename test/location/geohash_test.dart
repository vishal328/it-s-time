// D-02: the geohash the app sends (5 characters) and the cell centre it names the city from.
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/location/geohash.dart';

void main() {
  test('encodes known places to 5 characters', () {
    expect(geohashEncode(57.64911, 10.40744), 'u4pru'); // Jutland (the classic example)
    expect(geohashEncode(12.9763, 77.5929), 'tdr1v'); // Bengaluru
    expect(geohashEncode(-33.8688, 151.2093), 'r3gx2'); // Sydney
    expect(geohashEncode(40.7128, -74.0060), 'dr5re'); // New York
    expect(geohashEncode(12.9763, 77.5929), hasLength(nearbyGeohashLength));
  });

  test('the centre lies in the same cell, and nearby spots share it', () {
    final c = geohashCenter('tdr1v');
    expect(geohashEncode(c.lat, c.lng), 'tdr1v');
    expect(geohashEncode(12.9770, 77.5935), 'tdr1v');
  });

  test('refuses what is not a coordinate or a geohash', () {
    expect(() => geohashEncode(91, 0), throwsArgumentError);
    expect(() => geohashEncode(0, double.nan), throwsArgumentError);
    expect(() => geohashCenter('tdr1a'), throwsArgumentError);
  });
}
