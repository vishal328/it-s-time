// The app's UI sounds and the "feel" of an action: each kind of action has one short sound (made for
// Vibra, assets/sounds/) and its matching haptic, played together through [Feel], so the same action
// sounds and feels the same everywhere:
//
//   Feel.tick()     swiping cards or tabs, picking a chip, a toggle   (selection click)
//   Feel.pop()      like, double-tap like, a reaction, follow, a pick (light impact)
//   Feel.send()     a message sent, the Hi wave, a post published     (light impact)
//   Feel.receive()  a message arriving in the chat you have open      (no haptic)
//   Feel.success()  vibe set, setup finished                          (medium impact)
//   Feel.unlock()   a SOULMATE letter unlocked                        (heavy impact)
//
// The sounds are quiet system sounds: on Android they use the system-sound volume (so silent and
// vibrate mode mute them), on iPhone they follow the ring/silent switch, and they never pause or duck
// music you are playing. Settings > Sounds turns them off (haptics stay). Under `flutter test` nothing
// plays: [played] records what would have, for tests.
import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

enum UiSound { tick, pop, send, receive, success, unlock }

abstract final class VibraSound {
  /// Settings > Sounds (on unless turned off).
  static bool enabled = true;

  /// What played, in order (tests read it; it stays empty in the app).
  static final played = <UiSound>[];

  static final bool _test = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  static final _players = <UiSound, AudioPlayer>{};
  static final _last = <UiSound, DateTime>{};
  static Future<void>? _ready;

  /// How loud each sound plays (ticks are the quietest: they come in runs).
  static const _volume = {
    UiSound.tick: .35,
    UiSound.pop: .55,
    UiSound.send: .5,
    UiSound.receive: .5,
    UiSound.success: .55,
    UiSound.unlock: .6,
  };

  /// Loads the sounds once (the first play waits for it); safe to call again.
  static Future<void> init() => _ready ??= _load();

  static Future<void> _load() async {
    if (_test || kIsWeb) return;
    try {
      // iPhone: mix with other audio and follow the silent switch. Android's attributes are set on
      // each UI player below, not app-wide, so voice notes and calls keep theirs.
      final session = await AudioSession.instance;
      if (Platform.isIOS) {
        await session.configure(
          const AudioSessionConfiguration(
            avAudioSessionCategory: AVAudioSessionCategory.ambient,
            avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.mixWithOthers,
          ),
        );
      }
      for (final s in UiSound.values) {
        final p = AudioPlayer(handleInterruptions: false, androidApplyAudioAttributes: false, handleAudioSessionActivation: false);
        await p.setAndroidAudioAttributes(
          const AndroidAudioAttributes(contentType: AndroidAudioContentType.sonification, usage: AndroidAudioUsage.assistanceSonification),
        );
        await p.setAsset('assets/sounds/${s.name}.wav');
        await p.setVolume(_volume[s]!);
        _players[s] = p;
      }
    } catch (e) {
      // No sound is better than a crash: the haptics still play.
      debugPrint('UI sounds unavailable: $e');
    }
  }

  /// Plays [s] from the start (cutting itself off if it is still going). The same sound twice within
  /// 40 ms plays once, so a fast swipe ticks cleanly instead of buzzing.
  static void play(UiSound s) {
    if (!enabled) return;
    if (_test) {
      played.add(s);
      return;
    }
    final now = DateTime.now();
    final last = _last[s];
    if (last != null && now.difference(last) < const Duration(milliseconds: 40)) return;
    _last[s] = now;
    unawaited(_play(s));
  }

  static Future<void> _play(UiSound s) async {
    try {
      await init();
      final p = _players[s];
      if (p == null) return;
      await p.seek(Duration.zero);
      unawaited(p.play());
    } catch (_) {}
  }
}

/// The sound and haptic of one kind of action, together (see the top of this file).
abstract final class Feel {
  static void tick() {
    HapticFeedback.selectionClick();
    VibraSound.play(UiSound.tick);
  }

  static void pop() {
    HapticFeedback.lightImpact();
    VibraSound.play(UiSound.pop);
  }

  static void send() {
    HapticFeedback.lightImpact();
    VibraSound.play(UiSound.send);
  }

  static void receive() => VibraSound.play(UiSound.receive);

  static void success() {
    HapticFeedback.mediumImpact();
    VibraSound.play(UiSound.success);
  }

  static void unlock() {
    HapticFeedback.heavyImpact();
    VibraSound.play(UiSound.unlock);
  }
}
