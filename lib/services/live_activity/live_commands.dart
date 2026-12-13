import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/stopwatch/stopwatch_controller.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/utils/safe_json.dart';

/// A button pressed on a Live Activity (iOS App Intent) or on an ongoing
/// notification (Android action), with the time it was pressed.
@immutable
class LiveCommand {
  const LiveCommand(this.type, {this.id = '', required this.at});

  /// From the iOS queue: {"type", "id", "at" (seconds since 1970)}.
  factory LiveCommand.fromMap(Map<Object?, Object?> m) => LiveCommand(
    m['type'] as String? ?? '',
    id: m['id'] as String? ?? '',
    at: DateTime.fromMillisecondsSinceEpoch(
      (((m['at'] as num?) ?? 0) * 1000).round(),
    ),
  );

  final String type;

  /// The location alarm or alarm it is for; empty for the stopwatch.
  final String id;
  final DateTime at;

  static const lap = 'stopwatch.lap';
  static const pause = 'stopwatch.pause';
  static const resume = 'stopwatch.resume';
  static const reset = 'stopwatch.reset';
  static const stopTracking = 'location.stop';
  static const openMap = 'location.open';
  static const alarmStop = 'alarm.stop';
  static const alarmSnooze = 'alarm.snooze';
  static const alarmSkipToday = 'alarm.skipToday';

  /// Action ids that are ours (the rest are reminder actions).
  static bool isLive(String? actionId) =>
      actionId != null &&
      (actionId.startsWith('stopwatch.') ||
          actionId.startsWith('location.') ||
          actionId.startsWith('alarm.'));

  bool get isStopwatch => type.startsWith('stopwatch.');

  @override
  String toString() => 'LiveCommand($type, $id, $at)';
}

/// The stopwatch after [type] pressed at [at]. Same rules as the screen's
/// buttons: Lap only while running, Resume only while paused.
StopwatchState applyStopwatchCommand(
  StopwatchState s,
  String type,
  DateTime at,
) {
  switch (type) {
    case LiveCommand.lap when s.running:
      return StopwatchState(
        accumulated: s.accumulated,
        startedAt: s.startedAt,
        lapTotals: [...s.lapTotals, s.elapsed(at)],
      );
    case LiveCommand.pause when s.running:
      return StopwatchState(accumulated: s.elapsed(at), lapTotals: s.lapTotals);
    case LiveCommand.resume when s.paused:
      return StopwatchState(
        accumulated: s.accumulated,
        startedAt: at,
        lapTotals: s.lapTotals,
      );
    case LiveCommand.reset:
      return const StopwatchState();
  }
  return s;
}

/// Applies commands straight to prefs, for the Android notification
/// action isolate (no providers there). The open app reloads when pinged
/// on [changedPort].
abstract final class LiveCommandStore {
  static const changedPort = 'its_time.live_changed';

  static StopwatchState loadStopwatch(SharedPreferences prefs) {
    final raw = prefs.getString(AppPrefKeys.stopwatch);
    if (raw == null) return const StopwatchState();
    return decodeObject(raw, StopwatchState.fromJson, const StopwatchState());
  }

  /// The stopwatch after [c]; saved.
  static Future<StopwatchState> applyStopwatch(
    SharedPreferences prefs,
    LiveCommand c,
  ) async {
    final next = applyStopwatchCommand(loadStopwatch(prefs), c.type, c.at);
    await prefs.setString(AppPrefKeys.stopwatch, jsonEncode(next.toJson()));
    return next;
  }

  /// Switches location alarm [id] off.
  static Future<void> stopTracking(SharedPreferences prefs, String id) async {
    final raw = prefs.getString(AppPrefKeys.locationAlarms);
    if (raw == null) return;
    final list = decodeList(raw, LocationAlarm.fromJson);
    await prefs.setString(
      AppPrefKeys.locationAlarms,
      jsonEncode([
        for (final a in list)
          (a.id == id ? a.copyWith(enabled: false) : a).toJson(),
      ]),
    );
  }
}
