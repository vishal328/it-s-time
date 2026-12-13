import 'package:flutter/material.dart';

import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/form_ui.dart' show AppSwitch;
import 'package:its_time/modules/alarms/alarm_edit_screen.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/alarms/alarm_ring_screen.dart';
import 'package:its_time/modules/alarms/alarm_sound_library.dart';
import 'package:its_time/modules/alarms/alarm_sound_screen.dart';
import 'package:its_time/modules/alarms/time_wheel.dart';

import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'sample_alarms.dart';

/// A page with a button that opens [screen] and keeps what it returns.
class _Opener<T> extends StatefulWidget {
  const _Opener(this.screen);

  final Widget screen;

  @override
  State<_Opener<T>> createState() => _OpenerState<T>();
}

class _OpenerState<T> extends State<_Opener<T>> {
  T? result;
  bool returned = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async {
          final v = await Navigator.of(context)
              .push<T>(MaterialPageRoute(builder: (_) => widget.screen));
          setState(() {
            result = v;
            returned = true;
          });
        },
        child: const Text('open'),
      ),
    ),
  );
}

Future<(ProviderContainer, AlarmFakes)> _pump(
  WidgetTester tester,
  Widget screen, {
  List<AlarmItem>? alarms,
  List<RecentSong>? songs,
}) async {
  r.useClock(alarmNow);
  await setPhoneSize(tester);
  // Pulses and the equaliser stand still, so frames can settle.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final fakes = AlarmFakes();
  final c = await pumpScreen(
    tester,
    screen,
    prefs: alarmPrefs(alarms, songs),
    overrides: fakes.overrides,
  );
  await tester.pumpAndSettle();
  return (c, fakes);
}

void main() {
  group('list', () {
    testWidgets('summary, counts and cards', (tester) async {
      await _pump(tester, const AlarmListScreen());
      expect(find.text('Alarms'), findsOneWidget);
      expect(find.text('3 on · 1 off'), findsOneWidget);
      expect(find.text('Next alarm in'), findsOneWidget);
      expect(find.text('9 h 32 min'), findsOneWidget);
      expect(find.text('Wake up · Tomorrow, 6:30 AM'), findsOneWidget);
      expect(find.text('6:30'), findsOneWidget);
      expect(find.text('Tomorrow'), findsOneWidget); // Meds, a one-off.
      expect(
        find.text('Tip: swipe an alarm left to delete it'),
        findsOneWidget,
      );
    });

    testWidgets('no alarm on hides the time', (tester) async {
      await _pump(tester, const AlarmListScreen(), alarms: [sampleAlarms.last]);
      expect(find.text('No alarms on'), findsOneWidget);
      expect(find.text('Next alarm in'), findsNothing);
    });

    testWidgets('the switch turns an alarm off', (tester) async {
      final (c, fakes) = await _pump(tester, const AlarmListScreen());
      await tester.tap(find.bySemanticsLabel('Wake up').last);
      await tester.pumpAndSettle();
      expect(c.read(alarmsProvider.notifier).byId('wake')!.enabled, isFalse);
      expect(fakes.engine.armed.containsKey(200000), isFalse);
      expect(find.text('2 on · 2 off'), findsOneWidget);
    });

    testWidgets('swipe to delete, then Undo', (tester) async {
      final (c, _) = await _pump(tester, const AlarmListScreen());
      await tester.drag(find.text('Gym'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(c.read(alarmsProvider).map((a) => a.id), isNot(contains('gym')));
      expect(find.text('Alarm deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(c.read(alarmsProvider).map((a) => a.id), contains('gym'));
    });
  });

  group('edit', () {
    int hourCount(WidgetTester tester) =>
        tester.widget<Wheel>(find.byKey(const ValueKey('hours'))).count;

    testWidgets('12-hour phone: hours 1-12 and an AM/PM wheel', (tester) async {
      await _pump(tester, const AlarmEditScreen());
      expect(hourCount(tester), 12);
      expect(find.byKey(const ValueKey('period')), findsOneWidget);
      expect(find.text('AM'), findsWidgets);
    });

    testWidgets('24-hour phone: hours 00-23 and no AM/PM', (tester) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: const AlarmEditScreen(),
          ),
        ),
      );
      expect(hourCount(tester), 24);
      expect(find.byKey(const ValueKey('period')), findsNothing);
      expect(find.text('AM'), findsNothing);
      expect(find.text('PM'), findsNothing);
      expect(find.text('06'), findsOneWidget);
    });

    testWidgets('new alarm: 6:30, Rings in, presets fill the days', (
      tester,
    ) async {
      await _pump(tester, const AlarmEditScreen());
      expect(find.text('New alarm'), findsOneWidget);
      expect(find.text('Rings in 9 h 32 min'), findsOneWidget);
      expect(find.text('Morning breeze'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);

      await tester.tap(find.text('Weekdays'));
      await tester.pumpAndSettle();
      // Saturday night → Monday 6:30.
      expect(find.text('Rings in 33 h 32 min'), findsOneWidget);
      for (final day in ['Monday', 'Friday']) {
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(day))
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
      }
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Sunday'))
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );
    });

    testWidgets('turning the minutes wheel updates Rings in', (tester) async {
      await _pump(tester, const AlarmEditScreen());
      tester.state<WheelState>(find.byKey(const ValueKey('minutes'))).step(1);
      await tester.pumpAndSettle();
      expect(find.text('Rings in 9 h 33 min'), findsOneWidget);
    });

    testWidgets('Save stores, arms and shows the toast with Undo', (
      tester,
    ) async {
      final (c, fakes) = await _pump(tester, const AlarmListScreen());
      await tester.tap(find.bySemanticsLabel('Add alarm'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Run');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final saved = c.read(alarmsProvider).last;
      expect(saved.label, 'Run');
      expect(saved.hour, 6);
      expect(saved.minute, 30);
      expect(saved.soundKind, AlarmSoundKind.tone);
      expect(
        fakes.engine.armed[saved.notificationId]?.dateTime,
        DateTime(2026, 12, 6, 6, 30),
      );
      expect(find.text('Alarm set for 6:30 AM, in 9 h 32 min'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(
        c.read(alarmsProvider).map((a) => a.id),
        isNot(contains(saved.id)),
      );
      expect(fakes.engine.armed.containsKey(saved.notificationId), isFalse);
    });

    testWidgets('the toast goes after 4 seconds', (tester) async {
      await _pump(tester, const AlarmListScreen());
      await tester.tap(find.bySemanticsLabel('Add alarm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlarmSavedToast), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byType(AlarmSavedToast), findsNothing);
    });

    testWidgets('Snooze picks 5/10/15/20 min', (tester) async {
      await _pump(tester, const AlarmEditScreen());
      await tester.tap(find.text('5 min'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15 min'));
      await tester.pumpAndSettle();
      expect(find.text('15 min'), findsOneWidget);
    });
  });

  group('sound', () {
    testWidgets('choosing a song selects it, Done trims and returns it', (
      tester,
    ) async {
      final (c, fakes) = await _pump(
        tester,
        const _Opener<AlarmSound>(
          AlarmSoundScreen(initial: AlarmSound.initial),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('BUILT-IN TONE · SELECTED'), findsOneWidget);

      await tester.tap(find.text('Choose from your music'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a song'), findsOneWidget);
      expect(find.text('Sunrise Band · 3:42'), findsOneWidget);
      expect(find.text('Unknown artist · 3:05'), findsOneWidget);
      await tester.tap(find.text('Morning vibes'));
      await tester.pumpAndSettle();
      expect(fakes.music.imported, [deviceVibes]);
      expect(fakes.importer.picks, 0);
      expect(find.text('YOUR MUSIC · SELECTED'), findsOneWidget);
      expect(find.text('From your phone · 3:42'), findsOneWidget);
      expect(find.text('Start from the best part'), findsOneWidget);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(RegExp('^Morning vibes, ')))
            .flagsCollection
            .isChecked,
        CheckedState.isTrue,
      );

      // Tap the waveform a fifth of the way in: 222 s × 0.2 ≈ 0:44.
      final wave = find.byType(StartPointWaveform);
      final box = tester.getRect(wave);
      await tester.tapAt(Offset(box.left + box.width * .2, box.center.dy));
      await tester.pumpAndSettle();
      expect(find.text('0:44'), findsOneWidget);
      expect(fakes.player.calls.last, 'file:${morningVibes.path}@44');

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      final opener = tester.state<_OpenerState<AlarmSound>>(
        find.byType(_Opener<AlarmSound>),
      );
      final sound = opener.result!;
      expect(sound.kind, AlarmSoundKind.file);
      expect(sound.filePath, morningVibes.path);
      expect(sound.startMs, 44000);
      expect(sound.trimmedPath, 'alarm_sounds/trimmed_from_44000.m4a');
      expect(fakes.trimmer.calls, [(morningVibes.path, 44000)]);
      final recent = c.read(recentSongsProvider).first;
      expect(recent.startMs, 44000);
      expect(fakes.player.calls.last, 'stop');
    });

    testWidgets('built-in tones, preview and get louder slowly', (
      tester,
    ) async {
      final (_, fakes) = await _pump(
        tester,
        const _Opener<AlarmSound>(
          AlarmSoundScreen(initial: AlarmSound.initial),
        ),
        songs: [lofi],
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('2:10 · Recently used'), findsOneWidget);
      expect(find.text('Start from the best part'), findsNothing);

      await tester.tap(find.text('Soft bells'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Play').first);
      await tester.pumpAndSettle();
      expect(fakes.player.calls, contains('asset:assets/tones/soft_bells.mp3'));

      await tester.tap(find.byType(AppSwitch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      final sound = tester
          .state<_OpenerState<AlarmSound>>(find.byType(_Opener<AlarmSound>))
          .result!;
      expect(sound.toneId, 'soft_bells');
      expect(sound.fadeIn, isFalse);
    });

    testWidgets('music list: search, preview and browse files', (tester) async {
      final (_, fakes) = await _pump(
        tester,
        const _Opener<AlarmSound>(
          AlarmSoundScreen(initial: AlarmSound.initial),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from your music'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'rain');
      await tester.pumpAndSettle();
      expect(find.text('Morning vibes'), findsNothing);
      expect(find.text('Rain on the roof'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.pumpAndSettle();
      expect(fakes.player.calls.last, 'uri:${deviceRain.uri}');

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No matching songs'), findsOneWidget);

      await tester.tap(find.text('Browse files instead'));
      await tester.pumpAndSettle();
      expect(fakes.importer.picks, 1);
      expect(find.text('YOUR MUSIC · SELECTED'), findsOneWidget);
    });

    testWidgets('music list asks for access first', (tester) async {
      final (_, fakes) = await _pump(
        tester,
        const _Opener<AlarmSound>(
          AlarmSoundScreen(initial: AlarmSound.initial),
        ),
      );
      fakes.music.allowed = MusicAccess.denied;
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from your music'));
      await tester.pumpAndSettle();
      expect(find.text('Allow access to your music'), findsOneWidget);
      expect(find.text('Morning vibes'), findsNothing);

      fakes.music.allowed = MusicAccess.granted;
      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();
      expect(find.text('Morning vibes'), findsOneWidget);
    });

    testWidgets('Back keeps the old sound', (tester) async {
      await _pump(
        tester,
        const _Opener<AlarmSound>(
          AlarmSoundScreen(initial: AlarmSound.initial),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Classic beep'));
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      final opener = tester.state<_OpenerState<AlarmSound>>(
        find.byType(_Opener<AlarmSound>),
      );
      expect(opener.returned, isTrue);
      expect(opener.result, isNull);
    });

    testWidgets('New alarm → Sound → song → Done → Save keeps the song', (
      tester,
    ) async {
      final (c, fakes) = await _pump(
        tester,
        const AlarmEditScreen(),
        alarms: const [],
      );
      await tester.tap(find.text('Sound'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from your music'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Morning vibes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Morning vibes'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final saved = c.read(alarmsProvider).single;
      expect(saved.soundKind, AlarmSoundKind.file);
      expect(saved.fileName, 'Morning vibes.mp3');
      expect(
        fakes.engine.armed[saved.notificationId]!.assetAudioPath,
        morningVibes.path,
      );
    });
  });

  group('ringing', () {
    testWidgets('Stop ends a one-off alarm', (tester) async {
      final meds = sampleAlarms[2];
      final (c, fakes) = await _pump(
        tester,
        AlarmRingScreen(notificationId: meds.notificationId),
        alarms: [meds],
      );
      fakes.engine.ring(meds.notificationId);
      expect(find.text('Meds'), findsOneWidget);
      expect(find.text('Snooze 5 min'), findsOneWidget);
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(c.read(alarmsProvider).single.enabled, isFalse);
    });

    testWidgets('Stop and Snooze close the ring screen', (tester) async {
      for (final button in ['Stop', 'Snooze 5 min']) {
        final meds = sampleAlarms[2];
        final (_, fakes) = await _pump(
          tester,
          _Opener<void>(AlarmRingScreen(notificationId: meds.notificationId)),
          alarms: [meds],
        );
        fakes.engine.ring(meds.notificationId);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        expect(find.byType(AlarmRingScreen), findsNothing, reason: button);
      }
    });

    testWidgets('Snooze uses the alarm snooze length', (tester) async {
      final gym = sampleAlarms[1].copyWith(snoozeMinutes: 10);
      final (c, fakes) = await _pump(
        tester,
        AlarmRingScreen(notificationId: gym.notificationId),
        alarms: [gym],
      );
      fakes.engine.ring(gym.notificationId);
      await tester.tap(find.text('Snooze 10 min'));
      await tester.pumpAndSettle();
      expect(
        c.read(alarmsProvider).single.snoozedUntil,
        alarmNow.add(const Duration(minutes: 10)),
      );
    });

    testWidgets('Preview alarm plays the sound and Stop closes it', (
      tester,
    ) async {
      final (_, fakes) = await _pump(tester, const AlarmEditScreen());
      await tester.tap(find.text('Preview alarm'));
      await tester.pumpAndSettle();
      expect(find.byType(AlarmRingScreen), findsOneWidget);
      expect(
        fakes.player.calls,
        contains('asset:assets/tones/morning_breeze.mp3'),
      );
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(find.byType(AlarmRingScreen), findsNothing);
      expect(fakes.player.calls.last, 'stop');
    });
  });
}
