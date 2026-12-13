import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_sound_library.dart';
import 'package:just_audio/just_audio.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Plays sounds in the app (not through the alarm). Tests swap in a fake.
abstract interface class SoundPlayer {
  Future<void> playAsset(String asset, {required double volume});
  Future<void> playFile(
    String relativePath, {
    required Duration from,
    required double volume,
  });

  /// A song still in the phone's library (`content://`, `ipod-library://`).
  Future<void> playUri(String uri, {required double volume});
  Future<void> setVolume(double volume);
  Future<void> stop();

  /// Fires when a sound ends by itself.
  Stream<void> get completed;
  Future<void> dispose();
}

class JustAudioSoundPlayer implements SoundPlayer {
  final _player = AudioPlayer();

  @override
  Future<void> playAsset(String asset, {required double volume}) async {
    await _player.setAsset(asset);
    await _player.setVolume(volume);
    unawaited(_player.play());
  }

  @override
  Future<void> playFile(
    String relativePath, {
    required Duration from,
    required double volume,
  }) async {
    await _player.setFilePath(
      await absoluteSoundPath(relativePath),
      initialPosition: from,
    );
    await _player.setVolume(volume);
    unawaited(_player.play());
  }

  @override
  Future<void> playUri(String uri, {required double volume}) async {
    await _player.setAudioSource(AudioSource.uri(Uri.parse(uri)));
    await _player.setVolume(volume);
    unawaited(_player.play());
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<void> get completed => _player.processingStateStream
      .where((s) => s == ProcessingState.completed)
      .map((_) {});

  @override
  Future<void> dispose() => _player.dispose();
}

final soundPlayerFactoryProvider = Provider<SoundPlayer Function()>(
  (ref) => JustAudioSoundPlayer.new,
);

/// What the preview is playing: a tone id or a song path; null when quiet.
final alarmPreviewProvider = NotifierProvider<AlarmPreview, String?>(
  AlarmPreview.new,
);

/// One preview at a time: starting another stops the first. The screen
/// that started it calls [stop] when it closes.
class AlarmPreview extends Notifier<String?> {
  SoundPlayer? _player;
  StreamSubscription<void>? _done;

  SoundPlayer get _p {
    if (_player == null) {
      _player = ref.read(soundPlayerFactoryProvider)();
      _done = _player!.completed.listen((_) => state = null);
    }
    return _player!;
  }

  @override
  String? build() {
    ref.onDispose(() {
      _done?.cancel();
      _player?.dispose();
    });
    return null;
  }

  Future<void> playTone(BuiltInTone tone, {double volume = 0.75}) =>
      _run(tone.id, () => _p.playAsset(tone.asset, volume: volume));

  Future<void> playSong(
    String relativePath, {
    Duration from = Duration.zero,
    double volume = 0.75,
  }) => _run(
    relativePath,
    () => _p.playFile(relativePath, from: from, volume: volume),
  );

  /// The alarm's own sound, as it will ring (Preview alarm).
  Future<void> playSound(AlarmSound s) async {
    final tone = BuiltInTone.byId(s.toneId) ?? BuiltInTone.morningBreeze;
    if (s.kind == AlarmSoundKind.file && s.filePath != null) {
      await playSong(
        s.filePath!,
        from: Duration(milliseconds: s.startMs),
        volume: s.volume,
      );
    } else {
      await playTone(tone, volume: s.volume);
    }
  }

  Future<void> setVolume(double volume) async {
    if (_player != null) await _player!.setVolume(volume);
  }

  Future<void> toggleTone(BuiltInTone tone, {double volume = 0.75}) =>
      state == tone.id ? stop() : playTone(tone, volume: volume);

  Future<void> toggleSong(
    String relativePath, {
    Duration from = Duration.zero,
    double volume = 0.75,
  }) => state == relativePath
      ? stop()
      : playSong(relativePath, from: from, volume: volume);

  /// A song from the phone's library, before it's copied into the app.
  Future<void> toggleUri(String uri, {double volume = 0.75}) =>
      state == uri ? stop() : _run(uri, () => _p.playUri(uri, volume: volume));

  Future<void> stop() async {
    if (!ref.mounted) return;
    state = null;
    if (_player != null) await _player!.stop();
  }

  Future<void> _run(String key, Future<void> Function() start) async {
    if (state != null) await _p.stop();
    state = key;
    try {
      await start();
    } on Object catch (e, st) {
      AppLog.error('Preview failed', e, st);
      if (state == key) state = null;
    }
  }
}
