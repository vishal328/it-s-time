import 'dart:async';
import 'dart:io' show Platform;

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/utils/app_colors.dart';

/// "Get louder slowly" fades in over this long.
const alarmFadeDuration = Duration(seconds: 30);

/// The `alarm` plugin's settings for [alarm] ringing at [at].
///
/// Sound: the phone's alarm sound, a bundled tone, or the user's song (its
/// trimmed copy when there is one, so it starts at the chosen point).
/// Volume: "Get louder slowly" fades from silence to [AlarmItem.volume] over
/// 30 s, otherwise it rings at that volume straight away.
AlarmSettings buildAlarmSettings(
  AlarmItem alarm,
  DateTime at,
  NotificationTexts texts, {
  bool? isIOS,
}) {
  final ios = isIOS ?? (!kIsWeb && Platform.isIOS);
  final String? audio = switch (alarm.soundKind) {
    AlarmSoundKind.system => null,
    AlarmSoundKind.tone =>
      (BuiltInTone.byId(alarm.toneId) ?? BuiltInTone.morningBreeze).asset,
    AlarmSoundKind.file => alarm.playPath,
  };
  final volume = alarm.volume.clamp(0.0, 1.0);
  return AlarmSettings(
    id: alarm.notificationId,
    dateTime: at,
    assetAudioPath: audio,
    volumeSettings: alarm.fadeIn
        ? VolumeSettings.fade(volume: volume, fadeDuration: alarmFadeDuration)
        : VolumeSettings.fixed(volume: volume),
    notificationSettings: NotificationSettings(
      title: texts.alarmTitle(alarm.label),
      body: texts.alarmBody(at),
      stopButton: texts.stop,
      icon: 'ic_notification',
      iconColor: AppColors.primary,
    ),
    vibrate: alarm.vibrate,
    // iOS can't ring once the app is killed: warn when that happens.
    warningNotificationOnKill: ios,
    payload: alarm.id,
  );
}

/// The OS side of alarms: the `alarm` plugin in the app, a memory copy in
/// tests.
abstract interface class AlarmEngine {
  Future<void> init(NotificationTexts texts);

  /// Arms (or re-arms) an alarm.
  Future<void> set(AlarmSettings settings);

  /// Disarms it, and stops it if it's ringing.
  Future<void> stop(int id);

  /// Armed alarms by id.
  Future<Map<int, AlarmSettings>> scheduled();

  /// Ids ringing now; emits on every change.
  Stream<Set<int>> get ringing;

  Set<int> get ringingNow;

  /// Language changed: new text for iOS's "app was closed" warning.
  Future<void> setKillWarning(NotificationTexts texts);
}

/// The `alarm` plugin.
class PluginAlarmEngine implements AlarmEngine {
  @override
  Future<void> init(NotificationTexts texts) async {
    await Alarm.init();
    await setKillWarning(texts);
  }

  @override
  Future<void> set(AlarmSettings settings) =>
      Alarm.set(alarmSettings: settings);

  @override
  Future<void> stop(int id) => Alarm.stop(id);

  @override
  Future<Map<int, AlarmSettings>> scheduled() async => {
    for (final a in await Alarm.getAlarms()) a.id: a,
  };

  @override
  Stream<Set<int>> get ringing =>
      Alarm.ringing.map((s) => {for (final a in s.alarms) a.id});

  @override
  Set<int> get ringingNow => {for (final a in Alarm.ringing.value.alarms) a.id};

  @override
  Future<void> setKillWarning(NotificationTexts texts) async {
    if (kIsWeb || !Platform.isIOS) return;
    await Alarm.setWarningNotificationOnKill(
      texts.killWarningTitle,
      texts.killWarningBody,
    );
  }
}

/// Keeps alarms in memory; rings only when told to ([ring]). The default
/// until `main` swaps in [PluginAlarmEngine], so tests never reach the
/// plugin.
class MemoryAlarmEngine implements AlarmEngine {
  final armed = <int, AlarmSettings>{};
  final _ringing = <int>{};
  final _changes = StreamController<Set<int>>.broadcast();

  @override
  Future<void> init(NotificationTexts texts) async {}

  @override
  Future<void> set(AlarmSettings settings) async =>
      armed[settings.id] = settings;

  @override
  Future<void> stop(int id) async {
    armed.remove(id);
    if (_ringing.remove(id)) _changes.add({..._ringing});
  }

  @override
  Future<Map<int, AlarmSettings>> scheduled() async => {...armed};

  @override
  Stream<Set<int>> get ringing => _changes.stream;

  @override
  Set<int> get ringingNow => {..._ringing};

  /// Starts ringing [id], as the OS would at its time.
  void ring(int id) {
    _ringing.add(id);
    _changes.add({..._ringing});
  }

  @override
  Future<void> setKillWarning(NotificationTexts texts) async {}
}
