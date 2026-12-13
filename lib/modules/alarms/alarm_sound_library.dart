import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_waveform/just_waveform.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:its_time/utils/safe_json.dart';
import 'package:its_time/services/telemetry/app_log.dart';
import 'package:its_time/services/telemetry/telemetry.dart';

/// Songs are copied here, inside the app's documents folder.
const alarmSoundsDir = 'alarm_sounds';

/// Bars in the "Start from the best part" waveform.
const waveformBars = 46;

/// The highlighted stretch after the start point.
const startWindow = Duration(seconds: 60);

/// The app's documents folder; the `alarm` plugin resolves relative paths
/// against it.
Future<String> documentsPath() async =>
    (await getApplicationDocumentsDirectory()).path;

/// Absolute path for a path relative to the documents folder.
Future<String> absoluteSoundPath(String relative) async =>
    '${await documentsPath()}/$relative';

final recentSongsProvider = NotifierProvider<RecentSongs, List<RecentSong>>(
  RecentSongs.new,
);

/// "Your music": the last 5 songs picked, newest first.
class RecentSongs extends Notifier<List<RecentSong>> {
  static const keep = 5;

  @override
  List<RecentSong> build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(AppPrefKeys.alarmRecentSongs);
    if (raw == null) return const [];
    return decodeList(raw, RecentSong.fromJson);
  }

  /// Puts [song] first (replacing an entry for the same file).
  Future<void> add(RecentSong song) async {
    final rest = state.where((s) => s.path != song.path).toList();
    state = [song, ...rest].take(keep).toList();
    await ref
        .read(sharedPreferencesProvider)
        .setString(
          AppPrefKeys.alarmRecentSongs,
          jsonEncode([for (final s in state) s.toJson()]),
        );
  }
}

/// Picks a song and copies it into the app. Tests swap in a fake.
abstract interface class SongImporter {
  /// Null when the picker was cancelled or the file couldn't be read.
  Future<RecentSong?> pick();
}

final songImporterProvider = Provider<SongImporter>(
  (ref) => const FileSongImporter(),
);

class FileSongImporter implements SongImporter {
  const FileSongImporter();

  @override
  Future<RecentSong?> pick() async {
    final file = await FilePicker.pickFile(type: FileType.audio);
    if (file == null) return null;
    final docs = await documentsPath();
    await Directory('$docs/$alarmSoundsDir').create(recursive: true);
    final stamp = AppUtils.now().millisecondsSinceEpoch;
    final safe = file.name.replaceAll(RegExp(r'[^\w.\- ]'), '_');
    final relative = '$alarmSoundsDir/${stamp}_$safe';
    final out = File('$docs/$relative').openWrite();
    try {
      await out.addStream(file.readAsByteStream());
    } finally {
      await out.close();
    }
    return RecentSong(
      path: relative,
      name: file.name,
      durationMs: await _duration('$docs/$relative'),
    );
  }

  static Future<int?> _duration(String path) async {
    final player = AudioPlayer();
    try {
      return (await player.setFilePath(path))?.inMilliseconds;
    } on Object catch (e) {
      AppLog.info('Song length unknown: $e');
      return null;
    } finally {
      await player.dispose();
    }
  }
}

/// A song in the phone's music library (Android MediaStore, iOS Music).
class DeviceSong {
  const DeviceSong({
    required this.id,
    required this.title,
    required this.uri,
    this.artist,
    this.durationMs,
  });

  final String id;
  final String title;
  final String? artist;
  final int? durationMs;

  /// `content://…` on Android, `ipod-library://…` on iOS. Plays as is.
  final String uri;

  factory DeviceSong.fromMap(Map<Object?, Object?> m) => DeviceSong(
    id: '${m['id']}',
    title: (m['title'] as String?)?.trim().isNotEmpty == true
        ? (m['title'] as String).trim()
        : '${m['fileName'] ?? ''}',
    artist: switch (m['artist']) {
      final String a when a.trim().isNotEmpty && a != '<unknown>' => a.trim(),
      _ => null,
    },
    durationMs: (m['durationMs'] as num?)?.toInt(),
    uri: m['uri'] as String,
  );
}

enum MusicAccess { granted, denied, blocked }

/// The phone's own music, listed in the app. Tests swap in a fake.
abstract interface class DeviceMusic {
  Future<MusicAccess> access({bool ask = true});
  Future<List<DeviceSong>> songs();

  /// Copies [song] into the app; null when it couldn't be read.
  Future<RecentSong?> import(DeviceSong song);
}

final deviceMusicProvider = Provider<DeviceMusic>(
  (ref) => const ChannelDeviceMusic(),
);

/// Native side: `MainActivity.kt` (MediaStore) and `AppDelegate.swift`
/// (MPMediaQuery, DRM-free downloaded songs only).
class ChannelDeviceMusic implements DeviceMusic {
  const ChannelDeviceMusic();

  static const _channel = MethodChannel('its_time/device_music');

  /// Android 13+ asks for audio, older versions for storage; iOS for the
  /// media library.
  List<Permission> get _permissions => Platform.isIOS
      ? [Permission.mediaLibrary]
      : [Permission.audio, Permission.storage];

  @override
  Future<MusicAccess> access({bool ask = true}) async {
    try {
      var statuses = {for (final p in _permissions) p: await p.status};
      bool ok(Map<Permission, PermissionStatus> m) =>
          m.values.any((s) => s.isGranted || s.isLimited);
      if (ok(statuses)) return MusicAccess.granted;
      if (ask) {
        statuses = await _permissions.request();
        if (ok(statuses)) return MusicAccess.granted;
      }
      return statuses.values.any((s) => s.isPermanentlyDenied || s.isRestricted)
          ? MusicAccess.blocked
          : MusicAccess.denied;
    } on Object catch (e, st) {
      AppLog.error('Music access', e, st);
      return MusicAccess.denied;
    }
  }

  @override
  Future<List<DeviceSong>> songs() => Telemetry.trace(
    'device_music_list',
    () async {
      final raw = await _channel.invokeListMethod<Object?>('songs') ?? const [];
      return [
        for (final m in raw.whereType<Map<Object?, Object?>>())
          if (m['uri'] is String) DeviceSong.fromMap(m),
      ];
    },
  );

  @override
  Future<RecentSong?> import(DeviceSong song) =>
      Telemetry.trace('song_import', () => _import(song));

  Future<RecentSong?> _import(DeviceSong song) async {
    final docs = await documentsPath();
    await Directory('$docs/$alarmSoundsDir').create(recursive: true);
    final stamp = AppUtils.now().millisecondsSinceEpoch;
    final safe = song.title.replaceAll(RegExp(r'[^\w\- ]'), '_');
    // The native side adds the extension that fits the song's format.
    final path = await _channel.invokeMethod<String>('copy', {
      'uri': song.uri,
      'output': '$docs/$alarmSoundsDir/${stamp}_$safe',
    });
    if (path == null || !path.startsWith('$docs/')) return null;
    final relative = path.substring(docs.length + 1);
    final ext = relative.contains('.') ? relative.split('.').last : 'm4a';
    return RecentSong(
      path: relative,
      name: '${song.title}.$ext',
      durationMs: await FileSongImporter._duration(path) ?? song.durationMs,
    );
  }
}

/// Makes a copy of a song that starts at the chosen point, because the
/// `alarm` plugin always plays from the beginning. Native: iOS
/// `AVAssetExportSession`, Android `MediaExtractor` + `MediaMuxer`.
abstract interface class AudioTrimmer {
  /// Path (relative to documents) of the copy, or null when it failed.
  Future<String?> trim(String relativePath, int startMs);
}

final audioTrimmerProvider = Provider<AudioTrimmer>(
  (ref) => const ChannelAudioTrimmer(),
);

class ChannelAudioTrimmer implements AudioTrimmer {
  const ChannelAudioTrimmer();

  static const _channel = MethodChannel('its_time/trim_audio');

  @override
  Future<String?> trim(String relativePath, int startMs) async {
    if (startMs <= 0) return null;
    return Telemetry.trace('song_trim', () => _trim(relativePath, startMs));
  }

  Future<String?> _trim(String relativePath, int startMs) async {
    try {
      final docs = await documentsPath();
      final name = relativePath
          .split('/')
          .last
          .replaceAll(RegExp(r'\.[^.]*$'), '');
      // The native side adds the extension that fits the song's format.
      final path = await _channel.invokeMethod<String>('trim', {
        'input': '$docs/$relativePath',
        'output': '$docs/$alarmSoundsDir/${name}_from_$startMs',
        'startMs': startMs,
      });
      if (path == null || !path.startsWith('$docs/')) return null;
      return path.substring(docs.length + 1);
    } on Object catch (e, st) {
      AppLog.error('Trim failed', e, st);
      return null;
    }
  }
}

/// [waveformBars] heights (0–1) for a song. Tests swap in a fake.
abstract interface class WaveformReader {
  Future<List<double>> bars(RecentSong song);
}

final waveformReaderProvider = Provider<WaveformReader>(
  (ref) => const JustWaveformReader(),
);

final songWaveformProvider = FutureProvider.family<List<double>, RecentSong>(
  (ref, song) => ref.read(waveformReaderProvider).bars(song),
);

/// Real amplitudes from the file (`just_waveform`); if that fails, fixed
/// bars seeded from the name so the row still looks like a song.
class JustWaveformReader implements WaveformReader {
  const JustWaveformReader();

  @override
  Future<List<double>> bars(RecentSong song) =>
      Telemetry.trace('song_waveform', () => _bars(song));

  Future<List<double>> _bars(RecentSong song) async {
    File? cache;
    try {
      final docs = await documentsPath();
      cache = File('$docs/$alarmSoundsDir/${song.path.hashCode}.wave');
      if (!cache.existsSync()) {
        final progress = JustWaveform.extract(
          audioInFile: File('$docs/${song.path}'),
          waveOutFile: cache,
          zoom: const WaveformZoom.pixelsPerSecond(10),
        );
        await progress
            .firstWhere((p) => p.waveform != null)
            .timeout(const Duration(seconds: 30));
      }
      final wave = await JustWaveform.parse(cache);
      return barsFromWaveform(wave);
    } on Object catch (e) {
      AppLog.info('Waveform: $e');
      // A half-written cache would fail every time: try afresh next time.
      try {
        if (cache != null && cache.existsSync()) cache.deleteSync();
      } on Object {
        // Nothing more to do.
      }
      return seededBars(song.name);
    }
  }
}

/// Peaks of [wave] in [waveformBars] buckets, scaled so the loudest is 1.
List<double> barsFromWaveform(Waveform wave) {
  final n = wave.length;
  if (n == 0) return seededBars('');
  final peaks = List<double>.filled(waveformBars, 0);
  for (var b = 0; b < waveformBars; b++) {
    final from = b * n ~/ waveformBars;
    final to = math.max(from + 1, (b + 1) * n ~/ waveformBars);
    var peak = 0;
    for (var i = from; i < to && i < n; i++) {
      peak = math.max(
        peak,
        math.max(wave.getPixelMax(i).abs(), wave.getPixelMin(i).abs()),
      );
    }
    peaks[b] = peak.toDouble();
  }
  final top = peaks.reduce(math.max);
  if (top == 0) return seededBars('');
  return [for (final p in peaks) (p / top).clamp(0.15, 1.0)];
}

/// Fixed bars for [seed]: the same name always draws the same shape.
List<double> seededBars(String seed) {
  final r = math.Random(seed.hashCode);
  return [for (var i = 0; i < waveformBars; i++) 0.25 + r.nextDouble() * 0.75];
}
