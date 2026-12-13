import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/services/weather_service.dart';
import 'package:latlong2/latlong.dart';

import '../alarms/sample_alarms.dart';
import '../goals/sample_goals.dart';
import '../location/sample_location.dart';
import '../reminders/sample_reminders.dart';

/// The design's moment: Saturday 5 December, 9:16 PM.
final homeNow = DateTime(2026, 12, 5, 21, 16);

/// Surat, 22°, windy 24 km/h, night.
WeatherNow suratWeather({DateTime? at}) => WeatherNow(
  temperature: 22,
  windKmh: 24,
  code: 1,
  isDay: false,
  fetchedAt: at ?? AppUtils.now(),
  city: 'Surat',
);

const surat = LatLng(21.1702, 72.8311);

class FakeWeatherSource implements WeatherSource {
  FakeWeatherSource({this.result});

  WeatherNow? result;
  String? city = 'Surat';
  int calls = 0;

  @override
  Future<WeatherNow?> current(LatLng at) async {
    calls++;
    final r = result;
    return r == null
        ? null
        : WeatherNow(
            temperature: r.temperature,
            windKmh: r.windKmh,
            code: r.code,
            isDay: r.isDay,
            fetchedAt: AppUtils.now(),
          );
  }

  @override
  Future<String?> cityAt(LatLng at, {required String language}) async => city;
}

/// 4.2 km north of the "Home stop, Adajan" sample place.
const fourKmFromHome = LatLng(21.1959 + 4200 / 111195, 72.7933);

/// Everything the design's Home shows: Aarav, the alarms (Wake up 6:30
/// every day next), the location alarms, the goals (5-day streak) and the
/// reminders (Pay electricity bill tomorrow, 2 left).
Map<String, Object> homePrefs({String locale = 'en'}) => {
  ...alarmPrefs(),
  ...locationPrefs(),
  ...goalPrefs(),
  'reminders': remindersJson(sampleReminders),
  'locale': locale,
  'user_name': 'Aarav',
};

/// Fakes for Home: alarms, location (4.2 km from the home stop), weather
/// (Surat 22°, windy 24 km/h).
List<Override> homeOverrides({FakeWeatherSource? weather}) => [
  ...AlarmFakes().overrides,
  ...locationOverrides(
    source: FakeLocationSource(
      initial: GeoFix(fourKmFromHome, homeNow),
      here: surat,
    ),
  ),
  weatherSourceProvider.overrideWithValue(
    weather ?? FakeWeatherSource(result: suratWeather(at: homeNow)),
  ),
];
