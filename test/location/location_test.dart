import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/l10n/app_localizations_de.dart';
import 'package:its_time/l10n/app_localizations_en.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/drawer_data.dart';
import 'package:its_time/modules/location_alarms/geocoding_service.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_arrived_screen.dart';
import 'package:its_time/modules/location_alarms/location_confirm_screen.dart';
import 'package:its_time/modules/location_alarms/location_details_screen.dart';
import 'package:its_time/modules/location_alarms/location_draft.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_search_screen.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/location_alarms/location_tracking_screen.dart';
import 'package:its_time/modules/location_alarms/map_config.dart';
import 'package:its_time/modules/location_alarms/map_type_sheet.dart';
import 'package:its_time/modules/location_alarms/widgets/map_widgets.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:latlong2/latlong.dart';

import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'sample_location.dart';

/// Lets microtasks and stream events run.
Future<void> _flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<ProviderContainer> _container({
  List<LocationAlarm>? alarms,
  FakeLocationSource? source,
  FakeRinger? ringer,
}) async {
  final prefs = await fakePrefs(locationPrefs(alarms));
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      ...locationOverrides(source: source, ringer: ringer),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// [m] metres due north of Home stop.
LatLng _north(double m) =>
    LatLng(homePoint.latitude + m / 111195, homePoint.longitude);

Object? _fixture(String name) =>
    jsonDecode(File('test/location/fixtures/$name.json').readAsStringSync());

/// Home stop only, with [change] applied.
List<LocationAlarm> _homeOnly(LocationAlarm Function(LocationAlarm) change) => [
  change(sampleLocationAlarms.first),
];

/// A search that answers when [release] is called.
class _SlowGeocoding implements GeocodingService {
  final calls = <(String, Future<void>?)>[];
  final _pending = <Completer<List<PlaceResult>>>[];

  void release(int i, List<PlaceResult> r) => _pending[i].complete(r);

  @override
  Future<List<PlaceResult>> search(
    String query, {
    required String language,
    LatLng? near,
    Future<void>? cancel,
  }) {
    calls.add((query, cancel));
    final c = Completer<List<PlaceResult>>();
    _pending.add(c);
    return c.future;
  }

  @override
  Future<PlaceResult?> reverse(LatLng point, {required String language}) =>
      Future.value();
}

void main() {
  group('model', () {
    test('JSON round trip keeps every field', () {
      for (final a in sampleLocationAlarms) {
        expect(LocationAlarm.fromJson(a.toJson()), a);
      }
      final full = sampleLocationAlarms.first.copyWith(
        sound: () => AlarmSound.initial.withTone(BuiltInTone.softBells),
        vibrate: false,
        remindAt: () => 100,
      );
      expect(LocationAlarm.fromJson(full.toJson()), full);
    });

    test('old saves load with the new fields at their defaults', () {
      final old = {
        'id': 'home',
        'notificationId': 300000,
        'name': 'Home stop, Adajan',
        'lat': 21.1959,
        'lng': 72.7933,
        'radius': 300,
        'enabled': true,
        'lastRangAt': '2026-12-05T09:05:00.000',
        'createdAt': '2026-11-01T00:00:00.000',
      };
      final a = LocationAlarm.fromJson(old);
      expect(a.address, '');
      expect(a.placeType, PlaceType.other);
      expect(a.trigger, RingTrigger.arrive);
      expect(a.repeat, RingRepeat.once);
      expect(a.sound, isNull);
      expect(a.soundOrDefault, AlarmSound.initial);
      expect(a.vibrate, isTrue);
      expect(a.note, '');
      expect(a.remindAt, isNull);
      expect(a.lastRangAt, DateTime(2026, 12, 5, 9, 5));
    });

    test('types have the design icons and colours', () {
      expect(PlaceType.busStop.icon, 'bus');
      expect(PlaceType.busStop.color, const Color(0xFF2563EB));
      expect(PlaceType.home.color, const Color(0xFF22C55E));
      expect(PlaceType.work.icon, 'briefcase');
      expect(PlaceType.work.color, const Color(0xFF8B5CF6));
      expect(PlaceType.station.icon, 'train');
      expect(PlaceType.station.color, const Color(0xFF0EA5E9));
      expect(PlaceType.other.color, const Color(0xFFF97316));
    });

    test('notification ids stay in the 300 000 range', () {
      expect(NotificationIds.nextLocationAlarmId(const []), 300000);
      expect(NotificationIds.nextLocationAlarmId(const [300000, 7]), 300001);
    });

    test('distance filter grows with distance; high accuracy within 2 km', () {
      expect(distanceFilterFor(null), 200);
      expect(distanceFilterFor(4200), 200);
      expect(distanceFilterFor(1500), 50);
      expect(distanceFilterFor(400), 10);
      expect(highAccuracyFor(4200), isFalse);
      expect(highAccuracyFor(1500), isTrue);
    });

    test('ETA only when faster than 1 m/s', () {
      expect(etaMinutes(4200, null), isNull);
      expect(etaMinutes(4200, 0.8), isNull);
      expect(etaMinutes(4200, 10), 7);
    });

    test('average speed over the last two minutes', () {
      final t0 = DateTime(2026, 12, 5, 10);
      expect(
        averageSpeed([
          GeoFix(homePoint, t0.subtract(const Duration(minutes: 5)), speed: 30),
          GeoFix(homePoint, t0, speed: 8),
          GeoFix(homePoint, t0, speed: 12),
        ], t0),
        10,
      );
      final s = averageSpeed([
        GeoFix(homePoint, t0),
        GeoFix(_north(1000), t0.add(const Duration(seconds: 100))),
      ], t0.add(const Duration(seconds: 100)));
      expect(s, closeTo(10, 0.1));
    });

    test('distances read like the design', () {
      final en = AppLocalizationsEn();
      expect(LocaleFormats.distance(en, 'en', 847), '850 m');
      expect(LocaleFormats.distance(en, 'en', 1500), '1.5 km');
      expect(LocaleFormats.distance(en, 'en', 4213), '4.2 km');
      expect(
        LocaleFormats.distance(AppLocalizationsDe(), 'de', 4213),
        '4,2 km',
      );
    });

    test('coordinates: 4 decimals with N/S/E/W', () {
      expect(coordinatesText(homePoint), '21.1959° N, 72.7933° E');
      expect(
        coordinatesText(const LatLng(-33.86, -70.6)),
        '33.8600° S, 70.6000° W',
      );
    });

    test('zoom puts a radius at the asked size', () {
      final z = zoomForRadius(homePoint.latitude, 300, pixels: 40);
      expect(300 / metresPerPixel(homePoint.latitude, z), closeTo(40, 0.5));
    });

    test('map types: tiles and the exact credits', () {
      expect(
        MapTypeConfig.of(MapType.standard).attribution,
        '© OpenStreetMap contributors',
      );
      expect(MapTypeConfig.of(MapType.standard).darkFilter, isTrue);
      expect(
        MapTypeConfig.of(MapType.satellite).attribution,
        'Imagery © Esri, Maxar',
      );
      expect(MapTypeConfig.of(MapType.satellite).darkFilter, isFalse);
      expect(MapTypeConfig.of(MapType.terrain).maxZoom, 17);
      expect(
        MapTypeConfig.of(MapType.terrain).attribution,
        '© OpenTopoMap (CC-BY-SA)',
      );
      expect(
        MapTypeConfig.of(MapType.transit).attribution,
        '© OpenStreetMap · Transport layer',
      );
    });
  });

  group('geocoding', () {
    test('search: name, short address, category, nearest first', () {
      final found = NominatimGeocodingService.parseSearch(
        _fixture('nominatim_search'),
        near: farPoint,
      );
      expect(found.map((p) => p.name), [
        'Adajan Patiya bus stop',
        'Adajan Patiya Circle',
        'Adajan Patiya BRTS',
        'Surat',
      ]);
      final stop = found.first;
      expect(stop.address, 'Adajan Patiya, Adajan, Surat');
      expect(stop.category, PlaceCategory.bus);
      expect(stop.distanceMeters, closeTo(4190, 30));
      expect(found[1].category, PlaceCategory.pin);
      // amenity=bus_station → bus; no name → first part of the address.
      expect(found[2].category, PlaceCategory.bus);
      expect(found[2].address, 'Rander Road, Surat');
      expect(found[3].category, PlaceCategory.train);
    });

    test('search without a position keeps Nominatim order', () {
      final found = NominatimGeocodingService.parseSearch(
        _fixture('nominatim_search'),
      );
      expect(found.first.name, 'Adajan Patiya Circle');
      expect(found.first.distanceMeters, isNull);
      expect(NominatimGeocodingService.parseSearch({'error': 'x'}), isEmpty);
    });

    test('reverse: the full address without the country', () {
      final p = NominatimGeocodingService.parseReverse(
        _fixture('nominatim_reverse'),
      )!;
      expect(p.name, 'Adajan Patiya bus stop');
      expect(
        p.address,
        'Adajan Patiya, Hazira Road, Adajan, Surat, Gujarat 395009',
      );
      expect(p.point, homePoint);
      expect(p.category, PlaceCategory.bus);
      expect(
        NominatimGeocodingService.parseReverse({'error': 'Unable'}),
        isNull,
      );
    });

    test('categories map to icons and types', () {
      expect(PlaceCategory.of('highway', 'bus_stop'), PlaceCategory.bus);
      expect(PlaceCategory.of('railway', 'halt'), PlaceCategory.train);
      expect(
        PlaceCategory.of('public_transport', 'station'),
        PlaceCategory.train,
      );
      expect(PlaceCategory.of('shop', 'mall'), PlaceCategory.pin);
      expect(PlaceCategory.bus.placeType, PlaceType.busStop);
      expect(PlaceCategory.train.placeType, PlaceType.station);
    });

    test('match highlighting finds the typed part, case ignored', () {
      expect(matchParts('Adajan Patiya bus stop', 'adajan pat'), (
        '',
        'Adajan Pat',
        'iya bus stop',
      ));
      expect(matchParts('Hazira Road', 'road'), ('Hazira ', 'Road', ''));
      expect(matchParts('Surat', 'xyz'), isNull);
    });

    testWidgets('debounce 400 ms, 3 characters, cache and cancel', (
      tester,
    ) async {
      {
        final g = _SlowGeocoding();
        final s = PlaceSearcher(g, language: 'en');
        s.update('ad');
        await tester.pump(const Duration(seconds: 1));
        expect(g.calls, isEmpty);
        expect(s.phase, SearchPhase.idle);

        s.update('ada');
        await tester.pump(const Duration(milliseconds: 300));
        s.update('adaj');
        await tester.pump(const Duration(milliseconds: 399));
        expect(g.calls, isEmpty);
        expect(s.phase, SearchPhase.loading);
        await tester.pump(const Duration(milliseconds: 1));
        expect(g.calls.map((c) => c.$1), ['adaj']);

        // Typing again drops the request in flight.
        var cancelled = false;
        g.calls.first.$2!.then((_) => cancelled = true);
        s.update('adajan');
        await tester.pump();
        expect(cancelled, isTrue);
        g.release(0, const [adajanStop]);
        await tester.pump();
        expect(s.results, isEmpty);

        await tester.pump(const Duration(milliseconds: 400));
        g.release(1, const [adajanStop]);
        await tester.pump();
        expect(s.phase, SearchPhase.done);
        expect(s.results, [adajanStop]);

        // The same text again comes from memory.
        s.update('adajan p');
        await tester.pump(const Duration(milliseconds: 400));
        expect(g.calls.length, 3); // "adajan p" asked
        s.update('Adajan');
        expect(s.phase, SearchPhase.done);
        expect(s.results, [adajanStop]);
        await tester.pump(const Duration(seconds: 1));
        expect(g.calls.length, 3); // "Adajan" came from memory
        s.dispose();
      }
    });

    testWidgets('offline: an error, and Retry asks again', (tester) async {
      {
        final g = FakeGeocoding(offline: true);
        final s = PlaceSearcher(g, language: 'en')..update('adajan');
        await tester.pump(const Duration(milliseconds: 400));
        expect(s.phase, SearchPhase.error);
        g.offline = false;
        g.results = const [adajanStop];
        s.retry();
        await tester.pump(const Duration(milliseconds: 400));
        expect(s.phase, SearchPhase.done);
        expect(g.queries, ['adajan', 'adajan']);
        s.dispose();
      }
    });
  });

  group('tracking', () {
    test('watches only while a place is on, at the distance rate', () async {
      r.useClock(locationNow);
      final source = FakeLocationSource(initial: GeoFix(farPoint, locationNow));
      final c = await _container(alarms: _homeOnly((a) => a), source: source);
      c.listen(locationTrackerProvider, (_, _) {});
      await _flush();
      expect(source.watches.first, (200, false));
      expect(
        c.read(locationTrackerProvider).distanceTo(sampleLocationAlarms[0]),
        closeTo(4200, 50),
      );

      source.push(GeoFix(_north(1500), locationNow));
      await _flush();
      expect(source.watches.last, (50, true));
      // Progress from the first fix towards the ring.
      expect(
        c.read(locationTrackerProvider).progressTo(sampleLocationAlarms[0]),
        closeTo((4200 - 1500) / (4200 - 300), .02),
      );

      await c.read(locationAlarmsProvider.notifier).setEnabled('home', false);
      await _flush();
      expect(source.watching, isFalse);
      expect(c.read(locationTrackerProvider).fix, isNull);
    });

    test('does not watch without permission', () async {
      final source = FakeLocationSource(accessNow: LocationAccess.denied);
      final c = await _container(source: source);
      c.listen(locationTrackerProvider, (_, _) {});
      await _flush();
      expect(source.watches, isEmpty);
    });

    test('arrive, once: rings inside the radius, then switches off', () async {
      r.useClock(locationNow);
      final source = FakeLocationSource(initial: GeoFix(farPoint, locationNow));
      final ringer = FakeRinger();
      final c = await _container(
        alarms: _homeOnly((a) => a),
        source: source,
        ringer: ringer,
      );
      c.listen(locationTrackerProvider, (_, _) {});
      await _flush();
      source.push(GeoFix(_north(320), locationNow));
      await _flush();
      expect(ringer.rang, isEmpty);

      source.push(GeoFix(_north(250), locationNow));
      await _flush();
      expect(ringer.rang, ['home']);
      final home = c.read(locationAlarmsProvider.notifier).byId('home')!;
      expect(home.enabled, isFalse);
      expect(home.lastRangAt, locationNow);
      expect(c.read(locationTrackerProvider).arrival?.alarm.id, 'home');
      expect(source.watching, isFalse);
    });

    test('leave: rings going from inside to outside only', () async {
      r.useClock(locationNow);
      final source = FakeLocationSource(initial: GeoFix(farPoint, locationNow));
      final ringer = FakeRinger();
      final c = await _container(
        alarms: _homeOnly((a) => a.copyWith(trigger: RingTrigger.leave)),
        source: source,
        ringer: ringer,
      );
      c.listen(locationTrackerProvider, (_, _) {});
      await _flush();
      // Already outside at the start: nothing.
      expect(ringer.rang, isEmpty);
      source.push(GeoFix(_north(100), locationNow));
      await _flush();
      expect(ringer.rang, isEmpty);
      source.push(GeoFix(_north(400), locationNow));
      await _flush();
      expect(ringer.rang, ['home']);
    });

    LocationAlarm ring(
      LocationAlarm a, {
      required double metres,
      bool? wasInside,
      DateTime? now,
    }) => a;

    test('repeat rules, the weekend and the cool-down', () {
      final home = sampleLocationAlarms.first;
      final monday = DateTime(2026, 12, 7, 8);
      bool rings(LocationAlarm a, double m, bool? was, DateTime now) =>
          shouldRing(a, metres: m, wasInside: was, now: now);

      // Arrive: only on the way in.
      expect(rings(home, 250, null, monday), isTrue);
      expect(rings(home, 250, false, monday), isTrue);
      expect(rings(home, 250, true, monday), isFalse);
      expect(rings(home, 350, false, monday), isFalse);

      // Weekdays: rests on Saturday.
      final weekdays = home.copyWith(repeat: RingRepeat.weekdays);
      expect(rings(weekdays, 250, false, monday), isTrue);
      expect(rings(weekdays, 250, false, locationNow), isFalse);

      // Every time: not again within 30 minutes.
      final every = home.copyWith(
        repeat: RingRepeat.everyTime,
        lastRangAt: monday.subtract(const Duration(minutes: 20)),
      );
      expect(rings(every, 250, false, monday), isFalse);
      expect(
        rings(every, 250, false, monday.add(const Duration(minutes: 11))),
        isTrue,
      );
      // A once place has no cool-down (it's off after ringing).
      expect(
        rings(home.copyWith(lastRangAt: monday), 250, false, monday),
        isTrue,
      );

      // Off: never; "Remind at 100 m": as soon as you're within it.
      expect(rings(home.copyWith(enabled: false), 250, false, monday), isFalse);
      final remind = home.copyWith(enabled: false, remindAt: () => 100);
      expect(rings(remind, 150, true, monday), isFalse);
      expect(rings(remind, 90, true, monday), isTrue);
      ring(home, metres: 0);
    });

    test('after ringing: once off, weekdays and every time stay on', () async {
      final c = await _container(
        alarms: [
          sampleLocationAlarms[0],
          sampleLocationAlarms[1],
          sampleLocationAlarms[0]
              .copyWith(repeat: RingRepeat.everyTime)
              .copyWithId('every'),
        ],
      );
      final repo = c.read(locationAlarmsProvider.notifier);
      for (final id in ['home', 'office', 'every']) {
        await repo.markRang(id, locationNow);
      }
      expect(repo.byId('home')!.enabled, isFalse);
      expect(repo.byId('office')!.enabled, isTrue);
      expect(repo.byId('every')!.enabled, isTrue);
      expect(repo.byId('every')!.lastRangAt, locationNow);
    });

    test('Remind at 100 m: watched again, rings once, then clears', () async {
      r.useClock(locationNow);
      final source = FakeLocationSource(
        initial: GeoFix(_north(280), locationNow),
      );
      final ringer = FakeRinger();
      final c = await _container(
        alarms: _homeOnly((a) => a.copyWith(enabled: false)),
        source: source,
        ringer: ringer,
      );
      c.listen(locationTrackerProvider, (_, _) {});
      await c.read(locationAlarmsProvider.notifier).remindAt('home', 100);
      await _flush();
      expect(source.watching, isTrue);
      expect(ringer.rang, isEmpty);
      source.push(GeoFix(_north(80), locationNow));
      await _flush();
      expect(ringer.rang, ['home']);
      final home = c.read(locationAlarmsProvider.notifier).byId('home')!;
      expect(home.remindAt, isNull);
      expect(home.enabled, isFalse);
      expect(source.watching, isFalse);
    });

    test('the tracked place is the nearest arrive place checked today', () {
      final state = TrackingState(fix: GeoFix(farPoint, locationNow));
      // Saturday: the weekday office rests; Home stop is tracked.
      expect(state.tracked(sampleLocationAlarms, locationNow)!.$1.id, 'home');
      expect(state.tracked([sampleLocationAlarms[2]], locationNow), isNull);
      expect(
        const TrackingState().tracked(sampleLocationAlarms, locationNow),
        isNull,
      );
    });

    test('drawer counts places switched on', () async {
      final c = await _container();
      expect(c.read(drawerCountsProvider).locationAlarms, 2);
    });
  });

  group('draft', () {
    test('a picked place fills the name and type until changed by hand', () {
      final d = LocationDraft()..setPlace(adajanStop);
      expect(d.name, 'Adajan Patiya bus stop');
      expect(d.placeType, PlaceType.busStop);
      d
        ..setName('Home stop')
        ..setType(PlaceType.home)
        ..setPlace(
          const PlaceResult(name: 'Surat', address: '', lat: 1, lon: 2),
        );
      expect(d.name, 'Home stop');
      expect(d.placeType, PlaceType.home);
      expect(d.point, const LatLng(1, 2));
    });

    test('a Quick add type stays', () {
      final d = LocationDraft(type: PlaceType.work)..setPlace(adajanStop);
      expect(d.placeType, PlaceType.work);
    });

    test('radius stays in 100 m – 2 km', () {
      final d = LocationDraft()..setRadius(20);
      expect(d.radius, 100);
      d.setRadius(5000);
      expect(d.radius, 2000);
    });

    test('Recent keeps the last 5, newest first, no repeats', () async {
      final c = await _container();
      final recent = c.read(recentPlacesProvider.notifier);
      for (var i = 0; i < 6; i++) {
        await recent.add(
          PlaceResult(name: 'P$i', address: '', lat: i * 1.0, lon: 0),
        );
      }
      await recent.add(
        const PlaceResult(name: 'P3 again', address: '', lat: 3, lon: 0),
      );
      expect(c.read(recentPlacesProvider).map((p) => p.name), [
        'P3 again',
        'P5',
        'P4',
        'P2',
        'P1',
      ]);
    });
  });

  group('list', () {
    Future<ProviderContainer> pumpList(
      WidgetTester tester, {
      List<LocationAlarm>? alarms,
      FakeLocationSource? source,
    }) async {
      r.useClock(locationNow);
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        stillAnimations(const LocationListScreen()),
        prefs: locationPrefs(alarms),
        overrides: locationOverrides(source: source),
      );
      await tester.pumpAndSettle();
      return c;
    }

    testWidgets('header, Live card, places and their pills', (tester) async {
      await pumpList(tester);
      expect(find.text('2 on · 2 off'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('On the way to'), findsOneWidget);
      expect(find.text('4.2 km'), findsOneWidget);
      expect(find.text('Rings at 300 m. You can relax.'), findsOneWidget);
      expect(find.text('Your places'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('On arrival · within 300 m'), findsOneWidget);
      expect(find.text('On arrival · Mon to Fri'), findsOneWidget);
      expect(find.text('When I leave · within 200 m'), findsOneWidget);
      expect(find.text('On arrival · within 1 km'), findsOneWidget);
      expect(find.text('Tracking now'), findsOneWidget);
      expect(find.text('Every weekday'), findsOneWidget);
      expect(find.text('Reminder: take keys'), findsOneWidget);
      expect(find.text('Rang today, 9:05 AM'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Quick add'), 200);
      expect(find.text('Quick add'), findsOneWidget);
      for (final chip in ['Home', 'Work', 'Bus stop', 'Station']) {
        expect(find.bySemanticsLabel(chip), findsOneWidget);
      }
    });

    testWidgets('ETA shows when moving faster than 1 m/s', (tester) async {
      await pumpList(
        tester,
        source: FakeLocationSource(
          initial: GeoFix(farPoint, locationNow, speed: 10),
        ),
      );
      expect(find.text('about 7 min'), findsOneWidget);
    });

    testWidgets('"Rang Fri" on another day', (tester) async {
      final yesterday = sampleLocationAlarms[3].copyWith(
        lastRangAt: DateTime(2026, 12, 4, 9, 5),
      );
      await pumpList(tester, alarms: [yesterday]);
      expect(find.text('Rang Fri, 9:05 AM'), findsOneWidget);
      // Nothing on: no Live card.
      expect(find.text('Live'), findsNothing);
      expect(find.text('0 on · 1 off'), findsOneWidget);
    });

    testWidgets('no access: "Needs location access" on places that are on', (
      tester,
    ) async {
      await pumpList(
        tester,
        source: FakeLocationSource(accessNow: LocationAccess.denied),
      );
      expect(find.text('Needs location access'), findsNWidgets(2));
    });

    testWidgets('no places: the tip', (tester) async {
      await pumpList(tester, alarms: const []);
      expect(find.textContaining('Pick a spot on the map'), findsOneWidget);
      expect(find.text('Your places'), findsNothing);
    });

    testWidgets('switch turns a place on and off', (tester) async {
      final c = await pumpList(tester);
      await tester.tap(find.bySemanticsLabel('Surat railway station').last);
      await tester.pumpAndSettle();
      expect(
        c.read(locationAlarmsProvider.notifier).byId('station')!.enabled,
        isTrue,
      );
      expect(find.text('3 on · 1 off'), findsOneWidget);
    });

    testWidgets('swipe to delete, with Undo', (tester) async {
      final c = await pumpList(tester);
      await tester.drag(find.text('Office, Ring Road'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Office, Ring Road'), findsNothing);
      expect(find.text('Location alarm deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(c.read(locationAlarmsProvider).length, 4);
    });

    testWidgets('+ opens step 1; a place card opens Details to edit', (
      tester,
    ) async {
      await pumpList(tester);
      await tester.tap(find.bySemanticsLabel('Add location alarm'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationSearchScreen), findsOneWidget);
      expect(find.text('STEP 1 OF 3 · FIND THE PLACE'), findsOneWidget);
      await tester.tap(find.byType(SquareBackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Office, Ring Road'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationDetailsScreen), findsOneWidget);
      expect(find.text('Edit location alarm'), findsOneWidget);
      expect(find.text('Every weekday'), findsOneWidget);
    });

    testWidgets('the Live card opens On the way', (tester) async {
      await pumpList(tester);
      await tester.tap(find.text('On the way to'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationTrackingScreen), findsOneWidget);
    });

    testWidgets('Quick add Work with a saved Work opens Confirm there', (
      tester,
    ) async {
      await pumpList(tester);
      await tester.scrollUntilVisible(find.text('Quick add'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Work'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationConfirmScreen), findsOneWidget);
      expect(find.text('Office, Ring Road'), findsWidgets);
    });
  });

  group('add a place', () {
    Future<ProviderContainer> pumpFlow(
      WidgetTester tester, {
      FakeGeocoding? geocoding,
      FakeLocationSource? source,
      Map<String, Object> prefs = const {},
    }) async {
      r.useClock(locationNow);
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        stillAnimations(const LocationListScreen()),
        prefs: {...locationPrefs(), ...prefs},
        overrides: [
          ...locationOverrides(
            source:
                source ??
                FakeLocationSource(
                  initial: GeoFix(farPoint, locationNow),
                  here: farPoint,
                ),
            geocoding:
                geocoding ??
                FakeGeocoding(results: const [adajanStop], here: adajanStop),
          ),
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Add location alarm'));
      await tester.pumpAndSettle();
      return c;
    }

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    testWidgets('search: results with the match bold, then Confirm', (
      tester,
    ) async {
      final g = FakeGeocoding(results: const [adajanStop], here: adajanStop);
      await pumpFlow(tester, geocoding: g);
      expect(find.text('Where should it ring?'), findsOneWidget);
      expect(find.text('Current location'), findsOneWidget);
      expect(find.text('Pick on map'), findsOneWidget);

      await type(tester, 'ad');
      expect(g.queries, isEmpty);
      await type(tester, 'Adajan Pat');
      expect(g.queries, ['Adajan Pat']);
      expect(find.text('1 result'), findsOneWidget);
      expect(find.text('4.2 km'), findsOneWidget);
      final name = tester.widget<RichText>(
        find
            .descendant(
              of: find.bySemanticsLabel(RegExp('^Adajan Patiya bus stop')),
              matching: find.byType(RichText),
            )
            .first,
      );
      final spans = (name.text as TextSpan).children!.first as TextSpan;
      final bold = (spans.children![1] as TextSpan);
      expect(bold.text, 'Adajan Pat');
      expect(bold.style!.fontWeight, FontWeight.w800);

      await tester.tap(
        find.bySemanticsLabel(RegExp('^Adajan Patiya bus stop')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LocationConfirmScreen), findsOneWidget);
      expect(find.text('STEP 2 OF 3 · CONFIRM THE ADDRESS'), findsOneWidget);
      expect(find.text('21.1959° N, 72.7933° E'), findsOneWidget);
      expect(find.text('Drag the map to move the pin'), findsOneWidget);
      expect(
        find.text('Adajan Patiya, Hazira Road, Adajan, Surat, Gujarat 395009'),
        findsOneWidget,
      );
    });

    testWidgets('no results, and offline with Retry', (tester) async {
      final g = FakeGeocoding(here: adajanStop);
      await pumpFlow(tester, geocoding: g);
      await type(tester, 'zzzz');
      expect(
        find.text('No places found. Try a nearby landmark.'),
        findsOneWidget,
      );
      g.offline = true;
      await type(tester, 'zzzzz');
      expect(
        find.text("Can't search right now. Check your connection."),
        findsOneWidget,
      );
      g.offline = false;
      g.results = const [adajanStop];
      await tester.tap(find.text('Retry'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('1 result'), findsOneWidget);
    });

    testWidgets('Current location: your address, then Confirm', (tester) async {
      final g = FakeGeocoding(here: adajanStop);
      await pumpFlow(tester, geocoding: g);
      await tester.tap(find.bySemanticsLabel(RegExp('^Current location')));
      await tester.pumpAndSettle();
      expect(g.reversed, [farPoint]);
      expect(find.byType(LocationConfirmScreen), findsOneWidget);
      expect(find.text('Adajan Patiya bus stop'), findsWidgets);
    });

    testWidgets('the whole way: search, confirm, details, save', (
      tester,
    ) async {
      final source = FakeLocationSource(
        initial: GeoFix(farPoint, locationNow),
        here: farPoint,
        accessNow: LocationAccess.whenInUse,
      );
      final c = await pumpFlow(tester, source: source);
      await type(tester, 'Adajan');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm place'));
      await tester.pumpAndSettle();

      expect(find.byType(LocationDetailsScreen), findsOneWidget);
      expect(find.text('STEP 3 OF 3 · ALARM DETAILS'), findsOneWidget);
      // Bus stop picked from the search category.
      final busStop = find.bySemanticsLabel('Bus stop');
      expect(tester.getSemantics(busStop), isSemantics(isSelected: true));
      expect(find.text('300 m'), findsNWidgets(2));
      expect(find.text('Morning breeze'), findsOneWidget);
      expect(find.text('Add a note'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Home stop, Adajan');
      await tester.tap(find.text('When I leave'));
      await tester.tap(find.text('1 km'));
      await tester.pumpAndSettle();
      expect(find.text('1 km'), findsNWidgets(2));

      await tester.ensureVisible(find.text('Repeat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Repeat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Every time').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Note'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Wake up');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Wake up'), findsOneWidget);

      await tester.ensureVisible(find.text('Save location alarm'));
      await tester.tap(find.text('Save location alarm'));
      await tester.pumpAndSettle();
      expect(find.text('Ring with the app closed'), findsOneWidget);
      expect(find.textContaining('We never store or share'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(source.requests, ['always']);
      expect(source.notificationRequests, 1);

      expect(find.byType(LocationListScreen), findsOneWidget);
      expect(find.text('Location alarm saved'), findsOneWidget);
      final saved = c.read(locationAlarmsProvider).last;
      expect(saved.name, 'Home stop, Adajan');
      expect(saved.placeType, PlaceType.busStop);
      expect(saved.trigger, RingTrigger.leave);
      expect(saved.radius, 1000);
      expect(saved.repeat, RingRepeat.everyTime);
      expect(saved.note, 'Wake up');
      expect(saved.address, adajanStop.address);
      expect(saved.enabled, isTrue);
      expect(saved.notificationId, 300004);
      expect(c.read(recentPlacesProvider).first.name, adajanStop.name);
    });

    testWidgets('Save waits for a name', (tester) async {
      await pumpFlow(tester);
      await type(tester, 'Adajan');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm place'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      await tester.tap(find.text('Save location alarm'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationDetailsScreen), findsOneWidget);
    });

    testWidgets('the slider moves in steps of 50 m', (tester) async {
      await pumpFlow(tester);
      await type(tester, 'Adajan');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm place'));
      await tester.pumpAndSettle();
      final slider = find.byType(RadiusSlider);
      final box = tester.getRect(slider);
      await tester.tapAt(Offset(box.left + box.width / 2, box.center.dy));
      await tester.pumpAndSettle();
      // Halfway: 1050 m.
      expect(find.text('1.1 km'), findsOneWidget);
      expect(tester.widget<RadiusSlider>(slider).value, 1050);
    });
  });

  group('edit', () {
    testWidgets('Delete asks first', (tester) async {
      r.useClock(locationNow);
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        stillAnimations(const LocationListScreen()),
        prefs: locationPrefs(),
        overrides: locationOverrides(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Surat railway station'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this location alarm?'), findsOneWidget);
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.byType(LocationListScreen), findsOneWidget);
      expect(c.read(locationAlarmsProvider.notifier).byId('station'), isNull);
    });

    testWidgets('Change on the address card opens Confirm at the place', (
      tester,
    ) async {
      r.useClock(locationNow);
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        stillAnimations(const LocationListScreen()),
        prefs: locationPrefs(),
        overrides: locationOverrides(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Office, Ring Road'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationConfirmScreen), findsOneWidget);
      expect(find.text('21.1860° N, 72.8250° E'), findsOneWidget);
      await tester.tap(find.text('Confirm place'));
      await tester.pumpAndSettle();
      expect(find.text('Edit location alarm'), findsOneWidget);
    });
  });

  group('map type', () {
    testWidgets('picks a type at once and keeps it; Follow me on tracking', (
      tester,
    ) async {
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showMapTypeSheet(context, tracking: true),
            child: const Text('open'),
          ),
        ),
        prefs: locationPrefs(),
        overrides: locationOverrides(),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Map type'), findsOneWidget);
      expect(find.text('Streets and places'), findsOneWidget);
      expect(find.text('Follow me'), findsOneWidget);
      await tester.tap(find.text('Satellite'));
      await tester.pumpAndSettle();
      expect(c.read(mapSettingsProvider).type, MapType.satellite);
      expect(
        c.read(sharedPreferencesProvider).getString('location.mapType'),
        'satellite',
      );
      await tester.tap(find.byType(AppSwitch).at(1));
      await tester.pumpAndSettle();
      expect(c.read(mapSettingsProvider).showRings, isFalse);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Map type'), findsNothing);
    });

    testWidgets('the map button names the type and the credit follows', (
      tester,
    ) async {
      r.useClock(locationNow);
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        LocationConfirmScreen(draft: LocationDraft()..setPlace(adajanStop)),
        prefs: {...locationPrefs(), 'location.mapType': 'terrain'},
        overrides: locationOverrides(),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Map type: Terrain. Change'),
        findsOneWidget,
      );
      expect(find.text('© OpenTopoMap (CC-BY-SA)'), findsOneWidget);
      expect(find.bySemanticsLabel('Use my location'), findsOneWidget);
    });
  });

  group('on the way', () {
    testWidgets('stats, Stop tracking switches it off', (tester) async {
      r.useClock(locationNow);
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => const LocationTrackingScreen(alarmId: 'home'),
          ),
        ),
        prefs: locationPrefs(),
        overrides: locationOverrides(
          source: FakeLocationSource(
            initial: GeoFix(farPoint, locationNow, speed: 5),
          ),
        ),
      );
      c.listen(locationTrackerProvider, (_, _) {});
      await tester.pumpAndSettle();
      expect(find.text('Tracking'), findsOneWidget);
      expect(find.text('Rings here · 300 m'), findsOneWidget);
      expect(find.text('4.2 km'), findsOneWidget);
      expect(find.text('14 min'), findsOneWidget);
      expect(find.text('10:14 AM'), findsOneWidget);
      expect(find.textContaining('Battery saver on'), findsOneWidget);
      await tester.tap(find.text('Stop tracking'));
      await tester.pumpAndSettle();
      expect(
        c.read(locationAlarmsProvider.notifier).byId('home')!.enabled,
        isFalse,
      );
    });

    testWidgets('Ring now rings and shows the alarm', (tester) async {
      r.useClock(locationNow);
      final ringer = FakeRinger();
      await setPhoneSize(tester);
      await pumpScreen(
        tester,
        stillAnimations(const LocationTrackingScreen(alarmId: 'home')),
        prefs: locationPrefs(),
        overrides: locationOverrides(ringer: ringer),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ring now'));
      await tester.pumpAndSettle();
      expect(ringer.rang, ['home']);
      expect(find.byType(LocationArrivedScreen), findsOneWidget);
    });
  });

  group('arrival', () {
    Future<void> pumpArrived(
      WidgetTester tester,
      LocationAlarm alarm,
      FakeRinger ringer, {
      FakeLocationSource? source,
    }) async {
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => stillAnimations(
              LocationArrivedScreen(
                alarm: alarm,
                at: DateTime(2026, 12, 5, 21, 30),
              ),
            ),
          ),
        ),
        prefs: locationPrefs(),
        overrides: locationOverrides(ringer: ringer, source: source),
      );
      c.listen(locationTrackerProvider, (_, _) {});
      await tester.pumpAndSettle();
    }

    testWidgets('arrive: texts and "I\'m here, stop alarm"', (tester) async {
      final ringer = FakeRinger();
      await pumpArrived(
        tester,
        sampleLocationAlarms.first,
        ringer,
        source: FakeLocationSource(initial: GeoFix(_north(280), locationNow)),
      );
      expect(find.text('Location alarm · 9:30 PM'), findsOneWidget);
      expect(find.text("You're almost there!"), findsOneWidget);
      expect(find.text('Home stop, Adajan'), findsOneWidget);
      expect(find.text('280 m away · get ready to get off'), findsOneWidget);
      expect(find.text('Open map'), findsOneWidget);
      expect(find.text('Remind at 100 m'), findsOneWidget);
      await tester.tap(find.text("I'm here, stop alarm"));
      await tester.pumpAndSettle();
      expect(ringer.stopped, ['home']);
    });

    testWidgets('leave: the note; no Remind at 100 m', (tester) async {
      await pumpArrived(tester, sampleLocationAlarms[2], FakeRinger());
      expect(find.text("You've left!"), findsOneWidget);
      expect(find.text('take keys'), findsOneWidget);
      expect(find.text('Remind at 100 m'), findsNothing);
    });

    testWidgets('Remind at 100 m stops and arms the 100 m ring', (
      tester,
    ) async {
      final ringer = FakeRinger();
      await pumpArrived(tester, sampleLocationAlarms.first, ringer);
      await tester.tap(find.text('Remind at 100 m'));
      await tester.pumpAndSettle();
      expect(ringer.stopped, ['home']);
      final c = ProviderScope.containerOf(
        tester.element(find.byType(Navigator).first),
      );
      expect(
        c.read(locationAlarmsProvider.notifier).byId('home')!.remindAt,
        100,
      );
    });
  });
}

extension on LocationAlarm {
  /// A copy with another id (tests only).
  LocationAlarm copyWithId(String id) =>
      LocationAlarm.fromJson({...toJson(), 'id': id});
}
