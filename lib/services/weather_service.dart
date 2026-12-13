import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/locale_service.dart';
import 'package:latlong2/latlong.dart';
import 'package:its_time/services/telemetry/traced_http_client.dart';

/// Kinds of weather the tile can show, from the WMO `weather_code`.
enum WeatherKind {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  drizzle,
  rain,
  snow,
  storm,
}

WeatherKind weatherKindOf(int code) => switch (code) {
  0 => WeatherKind.clear,
  1 || 2 => WeatherKind.partlyCloudy,
  3 => WeatherKind.cloudy,
  45 || 48 => WeatherKind.fog,
  >= 51 && <= 57 => WeatherKind.drizzle,
  (>= 61 && <= 67) || (>= 80 && <= 82) => WeatherKind.rain,
  (>= 71 && <= 77) || 85 || 86 => WeatherKind.snow,
  >= 95 && <= 99 => WeatherKind.storm,
  _ => WeatherKind.cloudy,
};

/// Wind from this speed on shows "Windy" instead of the sky.
const windyFromKmh = 20;

/// Current weather where the phone last was.
@immutable
class WeatherNow {
  const WeatherNow({
    required this.temperature,
    required this.windKmh,
    required this.code,
    required this.isDay,
    required this.fetchedAt,
    this.city,
  });

  /// °C, rounded.
  final int temperature;
  final int windKmh;

  /// WMO weather code.
  final int code;
  final bool isDay;
  final DateTime fetchedAt;
  final String? city;

  WeatherKind get kind => weatherKindOf(code);

  bool get isWindy => windKmh >= windyFromKmh;

  /// Rain, drizzle and storms use the grey tile.
  bool get isRainy => switch (kind) {
    WeatherKind.drizzle || WeatherKind.rain || WeatherKind.storm => true,
    _ => false,
  };

  WeatherNow withCity(String? c) => WeatherNow(
    temperature: temperature,
    windKmh: windKmh,
    code: code,
    isDay: isDay,
    fetchedAt: fetchedAt,
    city: c,
  );

  Map<String, dynamic> toJson() => {
    'temperature': temperature,
    'wind': windKmh,
    'code': code,
    'isDay': isDay,
    'fetchedAt': fetchedAt.toIso8601String(),
    if (city != null) 'city': city,
  };

  static WeatherNow? fromJson(Object? j) {
    if (j is! Map<String, dynamic>) return null;
    try {
      return WeatherNow(
        temperature: j['temperature'] as int,
        windKmh: j['wind'] as int,
        code: j['code'] as int,
        isDay: j['isDay'] as bool,
        fetchedAt: DateTime.parse(j['fetchedAt'] as String),
        city: j['city'] as String?,
      );
    } on Object {
      return null;
    }
  }
}

/// Where weather comes from. Tests swap in a fake.
abstract interface class WeatherSource {
  /// Null when there's no network or the service fails.
  Future<WeatherNow?> current(LatLng at);

  /// City or town name at [at], or null.
  Future<String?> cityAt(LatLng at, {required String language});
}

/// Open-Meteo (free, no key) and Nominatim for the city (generic
/// User-Agent, one request per refresh).
class OpenMeteoWeather implements WeatherSource {
  OpenMeteoWeather({http.Client? client})
    : _client = client ?? TracedHttpClient();

  final http.Client _client;
  static const _timeout = Duration(seconds: 10);

  @override
  Future<WeatherNow?> current(LatLng at) async {
    try {
      final res = await _client
          .get(
            Uri.https('api.open-meteo.com', '/v1/forecast', {
              'latitude': at.latitude.toStringAsFixed(3),
              'longitude': at.longitude.toStringAsFixed(3),
              'current': 'temperature_2m,wind_speed_10m,weather_code,is_day',
            }),
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final c = (jsonDecode(res.body) as Map<String, dynamic>)['current'];
      if (c is! Map<String, dynamic>) return null;
      return WeatherNow(
        temperature: (c['temperature_2m'] as num).round(),
        windKmh: (c['wind_speed_10m'] as num).round(),
        code: (c['weather_code'] as num).toInt(),
        isDay: (c['is_day'] as num) == 1,
        fetchedAt: AppUtils.now(),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<String?> cityAt(LatLng at, {required String language}) async {
    try {
      final res = await _client
          .get(
            Uri.https('nominatim.openstreetmap.org', '/reverse', {
              'lat': '${at.latitude}',
              'lon': '${at.longitude}',
              'format': 'jsonv2',
              'zoom': '10',
              'accept-language': language,
            }),
            headers: const {'User-Agent': 'ItsTimeApp/1.0'},
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is! Map<String, dynamic>) return null;
      final address = data['address'];
      if (address is Map<String, dynamic>) {
        for (final k in ['city', 'town', 'village', 'county', 'state']) {
          final v = address[k] as String?;
          if (v != null && v.isNotEmpty) return v;
        }
      }
      final name = data['name'] as String?;
      return (name == null || name.isEmpty) ? null : name;
    } on Object {
      return null;
    }
  }
}

final weatherSourceProvider = Provider<WeatherSource>(
  (ref) => OpenMeteoWeather(),
);

/// Weather stays fresh this long; within it Home reads the cache.
const weatherCacheFor = Duration(minutes: 30);

const _cacheKey = 'home_weather';

final weatherProvider = AsyncNotifierProvider<WeatherController, WeatherNow?>(
  WeatherController.new,
);

/// The weather tile's data: cached in prefs for 30 min, then fetched
/// again for the phone's last known position. Null (no permission, no
/// position, no network) shows "Weather unavailable"; it never blocks
/// Home.
class WeatherController extends AsyncNotifier<WeatherNow?> {
  @override
  Future<WeatherNow?> build() async {
    final cached = WeatherNow.fromJson(_readCache());
    if (cached != null &&
        AppUtils.now().difference(cached.fetchedAt) < weatherCacheFor) {
      return cached;
    }
    return await _fetch() ?? cached;
  }

  /// Pull to refresh: fetch now, keep the old value if that fails.
  Future<void> refresh() async {
    final fresh = await _fetch();
    if (fresh != null && ref.mounted) state = AsyncData(fresh);
  }

  Object? _readCache() {
    final raw = ref.read(sharedPreferencesProvider).getString(_cacheKey);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<WeatherNow?> _fetch() async {
    try {
      return await _fetchOrThrow();
    } on Object {
      return null;
    }
  }

  Future<WeatherNow?> _fetchOrThrow() async {
    final location = ref.read(locationSourceProvider);
    if (await location.access() == LocationAccess.denied) return null;
    final at = await location.lastKnown();
    if (at == null) return null;
    final source = ref.read(weatherSourceProvider);
    final now = await source.current(at);
    if (now == null) return null;
    final language = AppLocales.effective(ref.read(profileProvider).localeCode);
    final weather = now.withCity(await source.cityAt(at, language: language));
    await ref
        .read(sharedPreferencesProvider)
        .setString(_cacheKey, jsonEncode(weather.toJson()));
    return weather;
  }
}
