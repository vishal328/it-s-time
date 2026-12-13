import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/services/live_activity/live_commands.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:its_time/utils/safe_json.dart';
import 'package:its_time/services/telemetry/analytics.dart';

/// One recorded lap.
@immutable
class Lap {
  const Lap({required this.number, required this.lap, required this.total});

  final int number;
  final Duration lap;
  final Duration total;
}

/// Saved stopwatch state. Running time is worked out from the wall clock
/// ([startedAt]), so it keeps counting while the app is closed.
@immutable
class StopwatchState {
  const StopwatchState({
    this.accumulated = Duration.zero,
    this.startedAt,
    this.lapTotals = const [],
  });

  /// Time counted before the current run.
  final Duration accumulated;

  /// When the current run started; null while paused or at zero.
  final DateTime? startedAt;

  /// Total time at each Lap press, oldest first.
  final List<Duration> lapTotals;

  bool get running => startedAt != null;

  bool get atZero => !running && accumulated == Duration.zero;

  bool get paused => !running && !atZero;

  Duration elapsed([DateTime? now]) {
    if (startedAt == null) return accumulated;
    final run = (now ?? AppUtils.now()).difference(startedAt!);
    return accumulated + (run.isNegative ? Duration.zero : run);
  }

  /// Time in the lap in progress.
  Duration currentLap([DateTime? now]) =>
      elapsed(now) - (lapTotals.isEmpty ? Duration.zero : lapTotals.last);

  /// Number of the lap in progress.
  int get currentLapNumber => lapTotals.length + 1;

  /// Recorded laps, newest first.
  List<Lap> get laps => [
    for (var i = lapTotals.length - 1; i >= 0; i--)
      Lap(
        number: i + 1,
        lap: lapTotals[i] - (i == 0 ? Duration.zero : lapTotals[i - 1]),
        total: lapTotals[i],
      ),
  ];

  Map<String, Object?> toJson() => {
    'accumulatedUs': accumulated.inMicroseconds,
    'startedAt': startedAt?.toIso8601String(),
    'lapTotalsUs': [for (final l in lapTotals) l.inMicroseconds],
  };

  factory StopwatchState.fromJson(Map<String, dynamic> j) => StopwatchState(
    accumulated: Duration(microseconds: j['accumulatedUs'] as int? ?? 0),
    startedAt: j['startedAt'] == null
        ? null
        : DateTime.parse(j['startedAt'] as String),
    lapTotals: [
      for (final l in (j['lapTotalsUs'] as List? ?? const []))
        Duration(microseconds: l as int),
    ],
  );
}

final stopwatchProvider = NotifierProvider<StopwatchController, StopwatchState>(
  StopwatchController.new,
);

class StopwatchController extends Notifier<StopwatchState> {
  @override
  StopwatchState build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(AppPrefKeys.stopwatch);
    if (raw == null) return const StopwatchState();
    return decodeObject(raw, StopwatchState.fromJson, const StopwatchState());
  }

  void start() {
    if (state.running) return;
    if (state.atZero) Analytics.stopwatchStarted();
    _set(
      StopwatchState(
        accumulated: state.accumulated,
        startedAt: AppUtils.now(),
        lapTotals: state.lapTotals,
      ),
    );
  }

  void pause() {
    if (!state.running) return;
    _set(
      StopwatchState(accumulated: state.elapsed(), lapTotals: state.lapTotals),
    );
  }

  void resume() => start();

  void lap() {
    if (!state.running) return;
    Analytics.stopwatchLap(state.lapTotals.length + 1);
    _set(
      StopwatchState(
        accumulated: state.accumulated,
        startedAt: state.startedAt,
        lapTotals: [...state.lapTotals, state.elapsed()],
      ),
    );
  }

  void reset() {
    Analytics.stopwatchReset();
    _set(const StopwatchState());
  }

  /// A Lap / Pause / Resume / Reset pressed outside the app (Live Activity
  /// or notification) at [at].
  void applyCommand(String type, DateTime at) {
    final next = applyStopwatchCommand(state, type, at);
    if (!identical(next, state)) _set(next);
  }

  void _set(StopwatchState s) {
    state = s;
    ref
        .read(sharedPreferencesProvider)
        .setString(AppPrefKeys.stopwatch, jsonEncode(s.toJson()));
  }
}

/// Lap numbers of the fastest and slowest laps; both null with fewer than
/// two laps or when every lap took the same time. Ties: the earliest wins.
({int? fastest, int? slowest}) fastestSlowest(List<Lap> laps) {
  if (laps.length < 2) return (fastest: null, slowest: null);
  final byNumber = [...laps]..sort((a, b) => a.number.compareTo(b.number));
  var fast = byNumber.first;
  var slow = byNumber.first;
  for (final l in byNumber.skip(1)) {
    if (l.lap < fast.lap) fast = l;
    if (l.lap > slow.lap) slow = l;
  }
  if (fast.lap == slow.lap) return (fastest: null, slowest: null);
  return (fastest: fast.number, slowest: slow.number);
}

/// `mm:ss.cc`, or `h:mm:ss.cc` from one hour (hundredths rounded down).
String formatStopwatch(Duration d) {
  final cs = d.inMilliseconds ~/ 10;
  final h = cs ~/ 360000;
  final m = (cs ~/ 6000) % 60;
  final s = (cs ~/ 100) % 60;
  final c = cs % 100;
  String two(int v) => v.toString().padLeft(2, '0');
  final rest = '${two(m)}:${two(s)}.${two(c)}';
  return h > 0 ? '$h:$rest' : rest;
}
