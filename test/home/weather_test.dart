import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/home_screen/bento/weather_tile.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/weather_service.dart';

import '../location/sample_location.dart' show FakeLocationSource;
import '../reminders/sample_reminders.dart' show useClock;
import '../test_helpers.dart';
import 'sample_home.dart';

void main() {
  test('weather codes', () {
    expect(weatherKindOf(0), WeatherKind.clear);
    expect(weatherKindOf(2), WeatherKind.partlyCloudy);
    expect(weatherKindOf(3), WeatherKind.cloudy);
    expect(weatherKindOf(45), WeatherKind.fog);
    expect(weatherKindOf(53), WeatherKind.drizzle);
    expect(weatherKindOf(63), WeatherKind.rain);
    expect(weatherKindOf(81), WeatherKind.rain);
    expect(weatherKindOf(73), WeatherKind.snow);
    expect(weatherKindOf(95), WeatherKind.storm);
  });

  test('sky: rain wins, then day or night', () {
    final w = suratWeather(at: homeNow);
    expect(skyOf(w, homeNow), WeatherSky.night);
    final rainy = WeatherNow(
      temperature: 20,
      windKmh: 5,
      code: 63,
      isDay: true,
      fetchedAt: homeNow,
    );
    expect(skyOf(rainy, homeNow), WeatherSky.rain);
    expect(skyOf(null, DateTime(2026, 12, 5, 10)), WeatherSky.day);
  });

  group('weather store', () {
    late FakeWeatherSource source;
    late FakeLocationSource location;

    Future<ProviderContainer> container([
      Map<String, Object> prefs = const {},
    ]) async {
      source = FakeWeatherSource(result: suratWeather(at: homeNow));
      location = FakeLocationSource(here: surat);
      final p = await fakePrefs(prefs);
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(p),
          weatherSourceProvider.overrideWithValue(source),
          locationSourceProvider.overrideWithValue(location),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('fetches with the city and caches for 30 min', () async {
      useClock(homeNow);
      final c = await container();
      final w = await c.read(weatherProvider.future);
      expect((w!.city, w.temperature, w.windKmh), ('Surat', 22, 24));
      expect(source.calls, 1);
      final cached = c
          .read(sharedPreferencesProvider)
          .getString('home_weather');
      expect(jsonDecode(cached!)['city'], 'Surat');
    });

    test('fresh cache: no request; stale: fetched again', () async {
      useClock(homeNow);
      final fresh = jsonEncode(
        suratWeather(at: homeNow.subtract(const Duration(minutes: 20)))
            .toJson(),
      );
      var c = await container({'home_weather': fresh});
      await c.read(weatherProvider.future);
      expect(source.calls, 0);

      final stale = jsonEncode(
        suratWeather(at: homeNow.subtract(const Duration(minutes: 40)))
            .toJson(),
      );
      c = await container({'home_weather': stale});
      await c.read(weatherProvider.future);
      expect(source.calls, 1);
    });

    test('no location permission: unavailable, nothing fetched', () async {
      useClock(homeNow);
      final c = await container();
      location.accessNow = LocationAccess.denied;
      expect(await c.read(weatherProvider.future), isNull);
      expect(source.calls, 0);
    });

    test('no network: the stale cache stays', () async {
      useClock(homeNow);
      final stale = jsonEncode(
        suratWeather(at: homeNow.subtract(const Duration(hours: 2))).toJson(),
      );
      final c = await container({'home_weather': stale});
      source.result = null;
      final w = await c.read(weatherProvider.future);
      expect(w?.temperature, 22);
    });
  });

  group('tile', () {
    Future<void> pumpTile(WidgetTester tester, WeatherNow? w) async {
      useClock(homeNow);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpScreen(
        tester,
        const Scaffold(
          body: Center(child: SizedBox(width: 170, child: WeatherTile())),
        ),
        overrides: [weatherProvider.overrideWith(() => _Fixed(w))],
      );
      await tester.pumpAndSettle();
    }

    testWidgets('city, temperature, windy line', (tester) async {
      await pumpTile(tester, suratWeather(at: homeNow));
      expect(find.text('Surat'), findsOneWidget);
      expect(find.text('22°'), findsOneWidget);
      expect(find.text('Windy · 24 km/h'), findsOneWidget);
    });

    testWidgets('unavailable: --° and the note', (tester) async {
      await pumpTile(tester, null);
      expect(find.text('--°'), findsOneWidget);
      expect(find.text('Weather unavailable'), findsOneWidget);
    });
  });
}

class _Fixed extends WeatherController {
  _Fixed(this.value);

  final WeatherNow? value;

  @override
  Future<WeatherNow?> build() async => value;
}
