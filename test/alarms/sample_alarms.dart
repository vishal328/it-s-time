import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:its_time/modules/alarms/alarm_engine.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_preview.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/alarms/alarm_sound_library.dart';
import 'package:its_time/utils/app_pref_keys.dart';

/// Saturday evening: the next 6:30 AM is "Tomorrow", 9 h 32 min away.
final alarmNow = DateTime(2026, 12, 5, 20, 58);

final _created = DateTime(2026, 12, 1);

final sampleAlarms = [
  AlarmItem(
    id: 'wake',
    notificationId: 200000,
    hour: 6,
    minute: 30,
    days: const {1, 2, 3, 4, 5, 6, 7},
    label: 'Wake up',
    createdAt: _created,
  ).withSound(AlarmSound.initial),
  AlarmItem(
    id: 'gym',
    notificationId: 200001,
    hour: 7,
    minute: 15,
    days: const {1, 3, 5},
    label: 'Gym',
    createdAt: _created,
  ),
  AlarmItem(
    id: 'meds',
    notificationId: 200002,
    hour: 9,
    minute: 0,
    label: 'Meds',
    createdAt: _created,
  ),
  AlarmItem(
    id: 'bed',
    notificationId: 200003,
    hour: 22,
    minute: 30,
    days: const {1, 2, 3, 4, 5},
    label: 'Bedtime',
    enabled: false,
    createdAt: _created,
  ),
];

/// Prefs with [alarms] saved (and English).
Map<String, Object> alarmPrefs([
  List<AlarmItem>? alarms,
  List<RecentSong>? songs,
]) => {
  'locale': 'en',
  AppPrefKeys.alarms: jsonEncode([
    for (final a in alarms ?? sampleAlarms) a.toJson(),
  ]),
  if (songs != null)
    AppPrefKeys.alarmRecentSongs: jsonEncode([
      for (final s in songs) s.toJson(),
    ]),
};

const morningVibes = RecentSong(
  path: 'alarm_sounds/1_Morning vibes.mp3',
  name: 'Morning vibes.mp3',
  durationMs: 222000,
);

const lofi = RecentSong(
  path: 'alarm_sounds/2_Lofi sunrise.m4a',
  name: 'Lofi sunrise.m4a',
  durationMs: 130000,
);

class FakeSongImporter implements SongImporter {
  FakeSongImporter([this.song = morningVibes]);

  final RecentSong? song;
  int picks = 0;

  @override
  Future<RecentSong?> pick() async {
    picks++;
    return song;
  }
}

const deviceVibes = DeviceSong(
  id: '1',
  title: 'Morning vibes',
  artist: 'Sunrise Band',
  durationMs: 222000,
  uri: 'content://media/external/audio/media/1',
);

const deviceRain = DeviceSong(
  id: '2',
  title: 'Rain on the roof',
  durationMs: 185000,
  uri: 'content://media/external/audio/media/2',
);

class FakeDeviceMusic implements DeviceMusic {
  FakeDeviceMusic({
    this.list = const [deviceVibes, deviceRain],
    this.allowed = MusicAccess.granted,
  });

  final List<DeviceSong> list;
  MusicAccess allowed;
  final imported = <DeviceSong>[];

  @override
  Future<MusicAccess> access({bool ask = true}) async => allowed;

  @override
  Future<List<DeviceSong>> songs() async => list;

  @override
  Future<RecentSong?> import(DeviceSong song) async {
    imported.add(song);
    return song.id == deviceVibes.id
        ? morningVibes
        : RecentSong(
            path: 'alarm_sounds/${song.id}.mp3',
            name: '${song.title}.mp3',
            durationMs: song.durationMs,
          );
  }
}

class FakeTrimmer implements AudioTrimmer {
  final calls = <(String, int)>[];

  @override
  Future<String?> trim(String relativePath, int startMs) async {
    calls.add((relativePath, startMs));
    return 'alarm_sounds/trimmed_from_$startMs.m4a';
  }
}

class FakeWaveform implements WaveformReader {
  @override
  Future<List<double>> bars(RecentSong song) async => seededBars(song.name);
}

class FakeSoundPlayer implements SoundPlayer {
  final calls = <String>[];
  final _done = StreamController<void>.broadcast();

  @override
  Future<void> playAsset(String asset, {required double volume}) async =>
      calls.add('asset:$asset');

  @override
  Future<void> playFile(
    String relativePath, {
    required Duration from,
    required double volume,
  }) async => calls.add('file:$relativePath@${from.inSeconds}');

  @override
  Future<void> playUri(String uri, {required double volume}) async =>
      calls.add('uri:$uri');

  @override
  Future<void> setVolume(double volume) async => calls.add('volume:$volume');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Stream<void> get completed => _done.stream;

  @override
  Future<void> dispose() async {}
}

/// Fakes for everything that would touch the OS.
class AlarmFakes {
  final engine = MemoryAlarmEngine();
  final importer = FakeSongImporter();
  final music = FakeDeviceMusic();
  final trimmer = FakeTrimmer();
  final player = FakeSoundPlayer();

  List<Override> get overrides => [
    alarmEngineProvider.overrideWithValue(engine),
    songImporterProvider.overrideWithValue(importer),
    deviceMusicProvider.overrideWithValue(music),
    audioTrimmerProvider.overrideWithValue(trimmer),
    waveformReaderProvider.overrideWithValue(FakeWaveform()),
    soundPlayerFactoryProvider.overrideWithValue(() => player),
  ];
}
