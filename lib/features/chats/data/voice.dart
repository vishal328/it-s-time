// Voice notes (G-04): recording (record: mono AAC in m4a at a low bitrate), playback (just_audio:
// play, pause, seek, speed) and a disk cache so a note downloads once. Each sits behind a small
// interface so tests can fake it.
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// The waveform a voice note carries: this many bars, 0 to 100.
const waveformBars = 40;

abstract interface class VoiceRecorder {
  /// Asks for the microphone the first time; true when it may record.
  Future<bool> permission();
  Future<void> start(String path);

  /// Loudness while recording, 0 (silence) to 1, about 10 times a second.
  Stream<double> levels();

  /// Stops and returns the file, or null if nothing was recorded.
  Future<String?> stop();

  /// Stops and throws the recording away.
  Future<void> cancel();
}

class RecordVoiceRecorder implements VoiceRecorder {
  final _r = AudioRecorder();

  @override
  Future<bool> permission() => _r.hasPermission();

  @override
  Future<void> start(String path) => _r.start(
    // Speech: mono AAC-LC at 32 kbps (about 240 KB a minute).
    const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 32000, sampleRate: 22050, numChannels: 1),
    path: path,
  );

  @override
  Stream<double> levels() => _r
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      // dBFS: speech sits between about -50 and 0.
      .map((a) => ((a.current + 50) / 50).clamp(0.0, 1.0));

  @override
  Future<String?> stop() => _r.stop();

  @override
  Future<void> cancel() => _r.cancel();
}

final voiceRecorderProvider = Provider<VoiceRecorder>((_) => RecordVoiceRecorder());

/// [levels] (0..1) as [waveformBars] values from 0 to 100 (averaged buckets; quiet notes still show).
List<int> waveformOf(List<double> levels) {
  if (levels.isEmpty) return List.filled(waveformBars, 0);
  final out = <int>[];
  for (var i = 0; i < waveformBars; i++) {
    final from = (i * levels.length / waveformBars).floor();
    final to = max(from + 1, ((i + 1) * levels.length / waveformBars).floor());
    final bucket = levels.sublist(min(from, levels.length - 1), min(to, levels.length));
    final avg = bucket.reduce((a, b) => a + b) / bucket.length;
    out.add((avg * 100).round().clamp(0, 100));
  }
  return out;
}

/// Plays one file.
abstract interface class VoiceEngine {
  /// Loads [path]; its length if known.
  Future<Duration?> load(String path);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration to);
  Future<void> setSpeed(double speed);
  Stream<Duration> get position;

  /// True when it reached the end.
  Stream<bool> get completed;
  Future<void> dispose();
}

class JustAudioEngine implements VoiceEngine {
  final _p = AudioPlayer();

  @override
  Future<Duration?> load(String path) => _p.setFilePath(path);
  @override
  Future<void> play() async => unawaited(_p.play());
  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> seek(Duration to) => _p.seek(to);
  @override
  Future<void> setSpeed(double speed) => _p.setSpeed(speed);
  @override
  Stream<Duration> get position => _p.positionStream;
  @override
  Stream<bool> get completed => _p.processingStateStream.map((s) => s == ProcessingState.completed);
  @override
  Future<void> dispose() => _p.dispose();
}

final voiceEngineProvider = Provider<VoiceEngine Function()>((_) => JustAudioEngine.new);

/// Voice notes on disk: each is downloaded once (by media ID) and played from the file afterwards.
class VoiceCache {
  VoiceCache({required this.dir, required this.download});
  final Future<Directory> Function() dir;
  final Future<void> Function(String url, String path) download;

  final _inflight = <String, Future<String>>{};

  Future<String> fileFor(String mediaId, String url) => _inflight.putIfAbsent(mediaId, () async {
    try {
      final d = Directory('${(await dir()).path}/voice');
      final path = '${d.path}/$mediaId.m4a';
      if (await File(path).exists()) return path;
      await d.create(recursive: true);
      final part = '$path.part';
      await download(url, part);
      await File(part).rename(path);
      return path;
    } finally {
      unawaited(Future.microtask(() => _inflight.remove(mediaId)));
    }
  });
}

final voiceCacheProvider = Provider<VoiceCache>(
  (_) => VoiceCache(
    dir: getApplicationCacheDirectory,
    // A plain client: the signed URL needs no token (and must not get one).
    download: (url, path) => Dio().download(url, path),
  ),
);

/// Where a new recording goes before it is sent.
final recordingPathProvider = Provider<Future<String> Function()>(
  (_) =>
      () async => '${(await getTemporaryDirectory()).path}/voice-${DateTime.now().microsecondsSinceEpoch}.m4a',
);
