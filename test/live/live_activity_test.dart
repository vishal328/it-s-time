import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/stopwatch/stopwatch_controller.dart';
import 'package:its_time/services/live_activity/android_live_activity_service.dart';
import 'package:its_time/services/live_activity/live_activity_coordinator.dart';
import 'package:its_time/services/live_activity/live_activity_service.dart';
import 'package:its_time/services/live_activity/live_commands.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:latlong2/latlong.dart';

import '../location/sample_location.dart';
import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';

/// Records every call.
class FakeLiveService implements LiveActivityService {
  final calls = <String>[];
  StopwatchState? stopwatch;
  LiveTrip? trip;
  LiveAlarm? alarm;

  @override
  Future<void> startNextAlarm(LiveAlarm a) async {
    alarm = a;
    calls.add('next:${a.id}');
  }

  @override
  Future<void> alarmRinging(LiveAlarm a) async {
    alarm = a;
    calls.add('ringing:${a.id}');
  }

  @override
  Future<void> startStopwatch(StopwatchState s) async {
    stopwatch = s;
    calls.add('startStopwatch');
  }

  @override
  Future<void> updateStopwatch(StopwatchState s) async {
    stopwatch = s;
    calls.add('updateStopwatch');
  }

  @override
  Future<void> startTrip(LiveTrip t) async {
    trip = t;
    calls.add('startTrip:${t.alarm.id}');
  }

  @override
  Future<void> updateTrip(LiveTrip t) async {
    trip = t;
    calls.add('updateTrip');
  }

  @override
  Future<void> end(LiveKind kind) async => calls.add('end:${kind.name}');
}

Future<void> _flush() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// [m] metres due north of Home stop.
LatLng _north(double m) =>
    LatLng(homePoint.latitude + m / 111195, homePoint.longitude);

final _en = NotificationTexts('en');

LiveTrip _trip({double distance = 1200, int? eta = 6, double progress = .72}) =>
    LiveTrip(
      alarm: sampleLocationAlarms.first,
      distance: distance,
      etaMinutes: eta,
      progress: progress,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDateFormatting);

  group('payloads (design words)', () {
    test('on the way', () {
      final p = LivePayloads.trip(_trip(), _en);
      expect(p['kind'], 'trip');
      expect(p['header'], "It's Time · Location alarm");
      expect(p['placeName'], 'Home stop, Adajan');
      expect(p['distanceText'], '1.2 km');
      expect(p['etaText'], 'about 6 min');
      expect(p['subtitle'], 'Rings at 300 m · about 6 min');
      expect(
        p['ringsAwayText'],
        'Rings when you are 300 m away. You can relax.',
      );
      expect(p['kindLabel'], 'Location alarm');
      expect(p['onText'], 'On');
      expect(p['openMapText'], 'Open map');
      expect(p['stopTrackingText'], 'Stop tracking');
      expect(p['progress'], .72);
      expect(p['alarmId'], 'home');
    });

    test('on the way, not moving: no ETA', () {
      final p = LivePayloads.trip(_trip(eta: null), _en);
      expect(p['etaText'], '');
      expect(p['subtitle'], 'Rings at 300 m');
    });

    test('stopwatch running: iOS counts from start minus earlier time', () {
      final s = StopwatchState(
        accumulated: const Duration(seconds: 20),
        startedAt: DateTime(2026, 12, 5, 10),
        lapTotals: const [
          Duration(seconds: 5),
          Duration(seconds: 10),
          Duration(seconds: 15),
        ],
      );
      final p = LivePayloads.stopwatch(s, _en);
      expect(p['running'], isTrue);
      expect(
        p['startEpoch'],
        DateTime(2026, 12, 5, 9, 59, 40).millisecondsSinceEpoch / 1000,
      );
      expect(p['lap'], 4);
      expect(p['header'], "It's Time · Stopwatch");
      expect(p['stopwatchTitle'], 'Stopwatch');
      expect(p['lapFormat'], 'Lap {n}');
      expect(p['runningText'], 'Stopwatch running');
      expect(p['pausedText'], 'Stopwatch paused');
      expect(
        [p['lapText'], p['pauseText'], p['resumeText']],
        ['Lap', 'Pause', 'Resume'],
      );
    });

    test('stopwatch paused: exact time for the hundredths', () {
      const s = StopwatchState(accumulated: Duration(milliseconds: 84370));
      final p = LivePayloads.stopwatch(s, _en);
      expect(p['running'], isFalse);
      expect(p['elapsedMs'], 84370);
    });

    test('alarm', () {
      final a = LiveAlarm(id: 'a1', time: DateTime(2026, 12, 6, 6, 30));
      final p = LivePayloads.alarm(a, _en, ringing: true);
      expect(p['kind'], 'ringing');
      expect(p['label'], 'Wake up');
      expect(p['timeShort'], '6:30');
      expect(p['timeFull'], '6:30 AM');
      expect(p['kindLabel'], "Alarm · It's Time");
      expect(p['header'], "It's Time · Alarm");
      expect(p['snoozeText'], 'Snooze 5 min');
      expect(p['stopText'], 'Stop');
      expect(p['turnOffText'], 'Turn off for today');
      expect(LivePayloads.alarm(a, _en, ringing: false)['kind'], 'nextAlarm');
    });

    test('another language', () {
      final p = LivePayloads.trip(
        _trip(distance: 4213),
        NotificationTexts('de'),
      );
      expect(p['distanceText'], '4,2 km');
      expect(p['openMapText'], 'Karte öffnen');
    });

    test('Android stopwatch texts', () {
      final running = StopwatchState(startedAt: DateTime(2026, 12, 5, 10));
      expect(AndroidLiveActivityService.stopwatchTexts(running, _en), (
        'Stopwatch running',
        'Lap 1',
      ));
      const paused = StopwatchState(accumulated: Duration(milliseconds: 84370));
      expect(AndroidLiveActivityService.stopwatchTexts(paused, _en), (
        'Stopwatch paused',
        '01:24.37 · Lap 1',
      ));
    });

    test('links', () {
      expect(LiveLinks.location('home'), 'itstime://location/home');
      expect(LiveLinks.idOf('itstime://location/home'), 'home');
      expect(LiveLinks.idOf('itstime://location'), '');
      expect(LiveLinks.idOf(null), '');
      expect(LiveKind.trip.activityId, 'its_time_trip');
      expect(NotificationIds.tripOngoing, 75415);
    });
  });

  group('commands', () {
    final t0 = DateTime(2026, 12, 5, 10);
    final running = StopwatchState(startedAt: t0);

    test('Lap, Pause, Resume use the time they were pressed', () {
      var s = applyStopwatchCommand(
        running,
        LiveCommand.lap,
        t0.add(const Duration(seconds: 10)),
      );
      expect(s.lapTotals, [const Duration(seconds: 10)]);
      s = applyStopwatchCommand(
        s,
        LiveCommand.pause,
        t0.add(const Duration(seconds: 25)),
      );
      expect(s.running, isFalse);
      expect(s.accumulated, const Duration(seconds: 25));
      // Lap does nothing while paused.
      expect(applyStopwatchCommand(s, LiveCommand.lap, t0).lapTotals.length, 1);
      final later = t0.add(const Duration(minutes: 1));
      s = applyStopwatchCommand(s, LiveCommand.resume, later);
      expect(s.startedAt, later);
      expect(
        s.elapsed(later.add(const Duration(seconds: 5))),
        const Duration(seconds: 30),
      );
      expect(applyStopwatchCommand(s, LiveCommand.reset, later).atZero, isTrue);
    });

    test('Resume does nothing at zero; Pause nothing while paused', () {
      const zero = StopwatchState();
      expect(
        identical(applyStopwatchCommand(zero, LiveCommand.resume, t0), zero),
        isTrue,
      );
      const paused = StopwatchState(accumulated: Duration(seconds: 3));
      expect(
        identical(applyStopwatchCommand(paused, LiveCommand.pause, t0), paused),
        isTrue,
      );
    });

    test('iOS queue entries', () {
      final c = LiveCommand.fromMap({
        'type': 'location.stop',
        'id': 'home',
        'at': t0.millisecondsSinceEpoch / 1000,
      });
      expect(c.type, LiveCommand.stopTracking);
      expect(c.id, 'home');
      expect(c.at, t0);
      expect(LiveCommand.isLive('stopwatch.lap'), isTrue);
      expect(LiveCommand.isLive('location.open'), isTrue);
      expect(LiveCommand.isLive('done'), isFalse);
      expect(LiveCommand.isLive(null), isFalse);
    });

    test('background isolate: prefs only', () async {
      final prefs = await fakePrefs({
        ...locationPrefs(),
        AppPrefKeys.stopwatch: jsonEncode(running.toJson()),
      });
      final s = await LiveCommandStore.applyStopwatch(
        prefs,
        LiveCommand(LiveCommand.pause, at: t0.add(const Duration(seconds: 7))),
      );
      expect(s.accumulated, const Duration(seconds: 7));
      expect(
        LiveCommandStore.loadStopwatch(prefs).accumulated,
        const Duration(seconds: 7),
      );

      await LiveCommandStore.stopTracking(prefs, 'home');
      final saved = [
        for (final j
            in jsonDecode(prefs.getString(AppPrefKeys.locationAlarms)!) as List)
          LocationAlarm.fromJson(j as Map<String, dynamic>),
      ];
      expect(saved.firstWhere((a) => a.id == 'home').enabled, isFalse);
      expect(saved.length, 4);
    });
  });

  group('coordinator', () {
    late FakeLiveService live;
    late FakeLocationSource source;

    Future<ProviderContainer> start({
      List<LocationAlarm>? alarms,
      LiveAlarm? next,
      LiveAlarm? ringing,
      Map<String, Object> prefs = const {},
    }) async {
      r.useClock(locationNow);
      live = FakeLiveService();
      source = FakeLocationSource();
      // Only the Home stop is on, so it is the trip.
      final p = await fakePrefs({
        ...locationPrefs(alarms ?? [sampleLocationAlarms.first]),
        ...prefs,
      });
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(p),
          liveActivityServiceProvider.overrideWithValue(live),
          ...locationOverrides(source: source),
          nextLiveAlarmProvider.overrideWithValue(next),
          ringingLiveAlarmProvider.overrideWithValue(ringing),
        ],
      );
      addTearDown(c.dispose);
      c.listen(liveActivityCoordinatorProvider, (_, _) {});
      await _flush();
      return c;
    }

    test('stopwatch: Start starts, Lap updates, Reset ends', () async {
      final c = await start(alarms: const []);
      expect(live.calls, ['end:stopwatch']); // clears a leftover one
      live.calls.clear();
      final sw = c.read(stopwatchProvider.notifier)..start();
      expect(live.calls, ['startStopwatch']);
      r.useClock(locationNow.add(const Duration(seconds: 9)));
      sw.lap();
      sw.pause();
      expect(live.calls, [
        'startStopwatch',
        'updateStopwatch',
        'updateStopwatch',
      ]);
      expect(live.stopwatch!.running, isFalse);
      sw.reset();
      expect(live.calls.last, 'end:stopwatch');
    });

    test('a running stopwatch shows again when the app starts', () async {
      await start(
        alarms: const [],
        prefs: {
          AppPrefKeys.stopwatch: jsonEncode(
            StopwatchState(startedAt: locationNow).toJson(),
          ),
        },
      );
      expect(live.calls, ['startStopwatch']);
    });

    test(
      'on the way: starts on the first fix, throttled, ends when off',
      () async {
        final c = await start();
        // Home stop is on; no position yet.
        expect(live.calls.where((x) => x.contains('Trip')), isEmpty);

        source.push(GeoFix(_north(2000), locationNow));
        await _flush();
        expect(live.calls.last, 'startTrip:home');
        expect(live.trip!.progress, 0);
        expect(live.trip!.distance, closeTo(2000, 15));

        // 50 m closer, 10 s later: not yet.
        r.useClock(locationNow.add(const Duration(seconds: 10)));
        source.push(
          GeoFix(_north(1950), locationNow.add(const Duration(seconds: 10))),
        );
        await _flush();
        expect(live.calls.where((x) => x == 'updateTrip'), isEmpty);

        // 150 m from the last update: now.
        source.push(
          GeoFix(_north(1850), locationNow.add(const Duration(seconds: 12))),
        );
        await _flush();
        expect(live.calls.last, 'updateTrip');
        expect(live.trip!.progress, closeTo(0.075, 0.003));

        // 30 s later, even without moving much.
        r.useClock(locationNow.add(const Duration(seconds: 45)));
        source.push(
          GeoFix(_north(1880), locationNow.add(const Duration(seconds: 45))),
        );
        await _flush();
        expect(live.calls.where((x) => x == 'updateTrip').length, 2);

        // The starting distance survives a restart of the app.
        expect(
          jsonDecode(
            c
                .read(sharedPreferencesProvider)
                .getString(AppPrefKeys.liveTripStarts)!,
          ),
          {'home': closeTo(2000, 15)},
        );

        await c.read(locationAlarmsProvider.notifier).setEnabled('home', false);
        await _flush();
        expect(live.calls.last, 'end:trip');
        expect(
          c
              .read(sharedPreferencesProvider)
              .getString(AppPrefKeys.liveTripStarts),
          isNull,
        );
      },
    );

    test('arriving rings and ends the trip', () async {
      await start();
      source.push(GeoFix(_north(800), locationNow));
      await _flush();
      expect(live.calls.last, 'startTrip:home');
      source.push(
        GeoFix(_north(100), locationNow.add(const Duration(minutes: 2))),
      );
      await _flush();
      expect(live.calls.last, 'end:trip');
    });

    test('Stop tracking and stopwatch buttons apply to the app', () async {
      final c = await start();
      final coordinator = c.read(liveActivityCoordinatorProvider);
      await coordinator.apply(
        LiveCommand(LiveCommand.stopTracking, id: 'home', at: locationNow),
      );
      expect(c.read(activeLocationAlarmsProvider), isEmpty);

      c.read(stopwatchProvider.notifier).start();
      await coordinator.apply(
        LiveCommand(
          LiveCommand.lap,
          at: locationNow.add(const Duration(seconds: 4)),
        ),
      );
      expect(c.read(stopwatchProvider).lapTotals, [const Duration(seconds: 4)]);

      String? opened;
      coordinator.onLink = (l) => opened = l;
      await coordinator.apply(
        LiveCommand(LiveCommand.openMap, id: 'home', at: locationNow),
      );
      expect(opened, 'itstime://location/home');
    });

    void goToBackground() {
      final b = TestWidgetsFlutterBinding.instance;
      b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      b.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      addTearDown(() {
        b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        b.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      });
    }

    test('next alarm starts on leaving the app, inside 8 hours', () async {
      final soon = LiveAlarm(
        id: 'a1',
        time: locationNow.add(const Duration(hours: 2)),
      );
      await start(alarms: const [], next: soon);
      expect(live.calls.where((x) => x.startsWith('next')), isEmpty);
      goToBackground();
      await _flush();
      expect(live.calls, contains('next:a1'));
      expect(live.alarm!.id, 'a1');
    });

    test('no next alarm 9 hours away', () async {
      final far = LiveAlarm(
        id: 'a2',
        time: locationNow.add(const Duration(hours: 9)),
      );
      await start(alarms: const [], next: far);
      goToBackground();
      await _flush();
      expect(live.calls.where((x) => x.startsWith('next')), isEmpty);
    });

    test('a ringing alarm shows its activity', () async {
      final now = LiveAlarm(id: 'a1', time: locationNow);
      await start(alarms: const [], ringing: now);
      expect(live.calls, contains('ringing:a1'));
    });
  });
}
