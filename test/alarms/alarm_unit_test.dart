import 'package:alarm/alarm.dart' show VolumeSettings;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:its_time/l10n/app_localizations_en.dart';
import 'package:its_time/modules/alarms/alarm_engine.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/profile_service.dart';

import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'sample_alarms.dart';

AlarmItem _alarm({
  int hour = 6,
  int minute = 30,
  Set<int> days = const {},
  bool enabled = true,
}) => AlarmItem(
  id: 'a',
  notificationId: 200000,
  hour: hour,
  minute: minute,
  days: days,
  enabled: enabled,
  createdAt: DateTime(2026),
);

Future<(ProviderContainer, AlarmFakes)> _repo([List<AlarmItem>? alarms]) async {
  final prefs = await fakePrefs(alarmPrefs(alarms ?? const []));
  final fakes = AlarmFakes();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      ...fakes.overrides,
    ],
  );
  addTearDown(c.dispose);
  c.listen(alarmsProvider, (_, _) {});
  return (c, fakes);
}

void main() {
  setUpAll(() => initializeDateFormatting());
  final en = AppLocalizationsEn();

  group('next ring', () {
    test('a one-off rings later today, or tomorrow once passed', () {
      final now = DateTime(2026, 12, 5, 5, 0);
      expect(_alarm().nextRing(now), DateTime(2026, 12, 5, 6, 30));
      expect(
        _alarm().nextRing(DateTime(2026, 12, 5, 6, 30)),
        DateTime(2026, 12, 6, 6, 30),
      );
      expect(_alarm(enabled: false).nextRing(now), isNull);
    });

    test('a repeating alarm skips days it is off', () {
      // Saturday evening; weekdays → Monday.
      final a = _alarm(days: AlarmPreset.weekdays.days);
      expect(a.nextRing(alarmNow), DateTime(2026, 12, 7, 6, 30));
    });

    test('Turn off for today skips that day only', () {
      final a = _alarm(days: AlarmPreset.everyDay.days)
          .copyWith(skipDate: () => DateTime(2026, 12, 6));
      expect(a.nextRing(alarmNow), DateTime(2026, 12, 7, 6, 30));
    });

    test('a snooze wins until it has passed', () {
      final a = _alarm().copyWith(
        snoozedUntil: () => DateTime(2026, 12, 5, 21, 5),
      );
      expect(a.nextRing(alarmNow), DateTime(2026, 12, 5, 21, 5));
      expect(
        a.nextRing(DateTime(2026, 12, 5, 21, 6)),
        DateTime(2026, 12, 6, 6, 30),
      );
    });
  });

  group('Rings in', () {
    test('9 h 32 min to tomorrow 6:30 from 8:58 PM', () {
      final at = _alarm().nextRing(alarmNow)!;
      expect(AlarmFormat.left(en, alarmNow, at), '9 h 32 min');
      expect(
        en.ringsInText(AlarmFormat.left(en, alarmNow, at)),
        'Rings in 9 h 32 min',
      );
    });

    test('rounds up part minutes and drops a zero hour', () {
      final now = DateTime(2026, 12, 5, 6, 0, 20);
      expect(
        ringsInDuration(now, DateTime(2026, 12, 5, 6, 30)),
        const Duration(minutes: 30),
      );
      expect(AlarmFormat.left(en, now, DateTime(2026, 12, 5, 6, 30)), '30 min');
      expect(AlarmFormat.left(en, now, DateTime(2026, 12, 5, 7, 0)), '1 h');
    });
  });

  test('presets fill the days and are recognised back', () {
    expect(AlarmPreset.once.days, isEmpty);
    expect(AlarmPreset.weekdays.days, {1, 2, 3, 4, 5});
    expect(AlarmPreset.everyDay.days, {1, 2, 3, 4, 5, 6, 7});
    expect(AlarmPreset.of({5, 4, 3, 2, 1}), AlarmPreset.weekdays);
    expect(AlarmPreset.of({1, 3}), isNull);
    expect(AlarmPreset.of({}), AlarmPreset.once);
  });

  group('sound settings → AlarmSettings', () {
    final texts = NotificationTexts('en');
    final at = DateTime(2026, 12, 6, 6, 30);

    test('a built-in tone plays its asset and fades in over 30 s', () {
      final s = buildAlarmSettings(
        _alarm().withSound(AlarmSound.initial.copyWith(volume: 0.6)),
        at,
        texts,
        isIOS: true,
      );
      expect(s.id, 200000);
      expect(s.dateTime, at);
      expect(s.assetAudioPath, 'assets/tones/morning_breeze.mp3');
      expect(
        s.volumeSettings,
        VolumeSettings.fade(volume: 0.6, fadeDuration: Duration(seconds: 30)),
      );
      expect(s.notificationSettings.title, 'Wake up');
      expect(s.notificationSettings.body, '6:30 AM · Tap to stop or snooze');
      expect(s.warningNotificationOnKill, isTrue);
    });

    test('"Get louder slowly" off rings at the volume straight away', () {
      final s = buildAlarmSettings(
        _alarm().withSound(
          AlarmSound.initial.copyWith(volume: 0.75, fadeIn: false),
        ),
        at,
        texts,
        isIOS: false,
      );
      expect(s.volumeSettings, const VolumeSettings.fixed(volume: 0.75));
      expect(s.warningNotificationOnKill, isFalse);
    });

    test('the system sound passes no file', () {
      final s = buildAlarmSettings(_alarm(), at, texts, isIOS: false);
      expect(s.assetAudioPath, isNull);
    });

    test('a song plays its trimmed copy when there is one', () {
      final song = AlarmSound.initial.withSong(morningVibes);
      final plain = buildAlarmSettings(
        _alarm().withSound(song),
        at,
        texts,
        isIOS: false,
      );
      expect(plain.assetAudioPath, morningVibes.path);
      final trimmed = buildAlarmSettings(
        _alarm().withSound(
          song.copyWith(
            startMs: 45000,
            trimmedPath: () => 'alarm_sounds/x_from_45000.m4a',
          ),
        ),
        at,
        texts,
        isIOS: false,
      );
      expect(trimmed.assetAudioPath, 'alarm_sounds/x_from_45000.m4a');
    });
  });

  group('JSON', () {
    test('round trip keeps the sound', () {
      final a = _alarm(days: {1, 3}).withSound(
        AlarmSound.initial
            .withSong(morningVibes)
            .copyWith(startMs: 45000, volume: 0.4, fadeIn: false),
      );
      expect(AlarmItem.fromJson(a.toJson()), a);
    });

    test('alarms saved before sounds load with the system sound', () {
      final old = AlarmItem.fromJson({
        'id': 'x',
        'notificationId': 200009,
        'hour': 7,
        'minute': 0,
        'days': [1, 2],
        'label': 'Old',
        'enabled': true,
        'vibrate': false,
        'snoozeMinutes': 10,
        'createdAt': '2026-01-01T00:00:00.000',
      });
      expect(old.soundKind, AlarmSoundKind.system);
      expect(old.volume, 0.75);
      expect(old.fadeIn, isTrue);
      expect(old.startMs, 0);
      expect(old.snoozeMinutes, 10);
    });
  });

  group('repository', () {
    test('saving arms the next time; switching off disarms', () async {
      r.useClock(alarmNow);
      final (c, fakes) = await _repo();
      final repo = c.read(alarmsProvider.notifier);
      final a = repo.draft(hour: 6, minute: 30);
      await repo.save(a);
      expect(
        fakes.engine.armed[a.notificationId]?.dateTime,
        DateTime(2026, 12, 6, 6, 30),
      );
      expect(repo.byId(a.id)!.armedFor, DateTime(2026, 12, 6, 6, 30));
      await repo.setEnabled(a.id, false);
      expect(fakes.engine.armed, isEmpty);
    });

    test('Stop switches a one-off off and re-arms a repeating one', () async {
      r.useClock(alarmNow);
      final (c, fakes) = await _repo([
        _alarm(),
        AlarmItem(
          id: 'b',
          notificationId: 200001,
          hour: 6,
          minute: 30,
          days: AlarmPreset.everyDay.days,
          createdAt: DateTime(2026),
        ),
      ]);
      final repo = c.read(alarmsProvider.notifier);
      await repo.resync();
      r.useClock(DateTime(2026, 12, 6, 6, 30, 5));
      fakes.engine.ring(200000);
      fakes.engine.ring(200001);
      await repo.stopRinging(200000);
      await repo.stopRinging(200001);
      expect(repo.byId('a')!.enabled, isFalse);
      expect(repo.byId('b')!.enabled, isTrue);
      expect(fakes.engine.armed.keys, [200001]);
      expect(
        fakes.engine.armed[200001]!.dateTime,
        DateTime(2026, 12, 7, 6, 30),
      );
    });

    test('Snooze rings again after the snooze length', () async {
      final ringAt = DateTime(2026, 12, 6, 6, 30, 5);
      r.useClock(ringAt);
      final (c, fakes) = await _repo([_alarm().copyWith(snoozeMinutes: 10)]);
      final repo = c.read(alarmsProvider.notifier);
      fakes.engine.ring(200000);
      await repo.snooze(200000);
      final snoozed = ringAt.add(const Duration(minutes: 10));
      expect(repo.byId('a')!.enabled, isTrue);
      expect(repo.byId('a')!.snoozedUntil, snoozed);
      expect(fakes.engine.armed[200000]!.dateTime, snoozed);
    });

    test('a one-off that rang while the app was closed switches off', () async {
      r.useClock(DateTime(2026, 12, 6, 9, 0));
      final (c, fakes) = await _repo([
        _alarm().copyWith(armedFor: () => DateTime(2026, 12, 6, 6, 30)),
      ]);
      final repo = c.read(alarmsProvider.notifier);
      await repo.resync();
      expect(repo.byId('a')!.enabled, isFalse);
      expect(fakes.engine.armed, isEmpty);
    });

    test('Turn off for today skips the next time', () async {
      r.useClock(alarmNow);
      final (c, fakes) = await _repo([_alarm(days: AlarmPreset.everyDay.days)]);
      final repo = c.read(alarmsProvider.notifier);
      await repo.skipNext('a');
      expect(repo.byId('a')!.skipDate, DateTime(2026, 12, 6));
      expect(
        fakes.engine.armed[200000]!.dateTime,
        DateTime(2026, 12, 7, 6, 30),
      );
    });

    test('delete disarms, and Undo arms it again', () async {
      r.useClock(alarmNow);
      final (c, fakes) = await _repo([_alarm()]);
      final repo = c.read(alarmsProvider.notifier);
      await repo.resync();
      final a = repo.byId('a')!;
      await repo.delete('a');
      expect(fakes.engine.armed, isEmpty);
      await repo.restore(a);
      expect(fakes.engine.armed.keys, [200000]);
    });

    test('the next alarm is the soonest one on', () {
      final next = nextAlarmOf(sampleAlarms, alarmNow)!;
      expect(next.alarm.id, 'wake');
      expect(next.at, DateTime(2026, 12, 6, 6, 30));
    });
  });
}
