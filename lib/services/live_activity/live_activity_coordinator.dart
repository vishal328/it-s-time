import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/stopwatch/stopwatch_controller.dart';
import 'package:its_time/services/live_activity/live_activity_service.dart';
import 'package:its_time/services/live_activity/live_commands.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// The next alarm, for the "Next alarm" activity; null with none on.
final nextLiveAlarmProvider = Provider<LiveAlarm?>((ref) {
  final next = nextAlarmOf(ref.watch(alarmsProvider), AppUtils.now());
  if (next == null) return null;
  return _liveAlarm(ref, next.alarm, next.at);
});

/// The alarm ringing now, for the "Alarm ringing" activity.
final ringingLiveAlarmProvider = Provider<LiveAlarm?>((ref) {
  final ids = ref.watch(ringingAlarmIdsProvider).value ?? const <int>{};
  for (final a in ref.watch(alarmsProvider)) {
    if (ids.contains(a.notificationId)) {
      return _liveAlarm(ref, a, a.armedFor ?? AppUtils.now());
    }
  }
  return null;
});

LiveAlarm _liveAlarm(Ref ref, AlarmItem a, DateTime at) {
  final l10n = ref.watch(notificationTextsProvider).l10n;
  final code = ref.watch(notificationTextsProvider).code;
  final repeat = AlarmFormat.repeatText(l10n, code, a);
  return LiveAlarm(
    id: a.id,
    time: at,
    label: a.label.trim().isEmpty ? null : a.label.trim(),
    repeatText: repeat,
  );
}

/// Stop / Snooze / Turn off for today pressed on an alarm activity.
final liveAlarmCommandsProvider = Provider<void Function(LiveCommand)>((ref) {
  return (c) {
    final repo = ref.read(alarmsProvider.notifier);
    final alarm = repo.byId(c.id);
    if (alarm == null) return;
    switch (c.type) {
      case LiveCommand.alarmStop:
        unawaited(repo.stopRinging(alarm.notificationId));
      case LiveCommand.alarmSnooze:
        unawaited(repo.snooze(alarm.notificationId));
      case LiveCommand.alarmSkipToday:
        unawaited(repo.skipNext(alarm.id));
    }
  };
});

final liveActivityCoordinatorProvider = Provider<LiveActivityCoordinator>((
  ref,
) {
  final c = LiveActivityCoordinator._(ref);
  c._start();
  return c;
});

/// Keeps the activities in step with the app: the stopwatch, the nearest
/// location alarm that is on, and the alarms above. Also applies the
/// buttons pressed on them ([apply]).
class LiveActivityCoordinator {
  LiveActivityCoordinator._(this._ref);

  final Ref _ref;

  /// Trip updates: at most every 30 s unless the distance changed 100 m.
  static const tripEvery = Duration(seconds: 30);
  static const tripMetres = 100.0;

  /// iOS keeps an activity up to 8 hours.
  static const nextAlarmWindow = Duration(hours: 8);

  LiveActivityService get _service => _ref.read(liveActivityServiceProvider);

  String? _tripId;
  DateTime? _tripAt;
  double? _tripDistance;
  LiveAlarm? _nextShown;
  LiveAlarm? _ringingShown;

  /// "Open map" on Android: the app opens this link.
  void Function(String link)? onLink;

  void _start() {
    _ref.listen(stopwatchProvider, _syncStopwatch, fireImmediately: true);
    _ref.listen(activeLocationAlarmsProvider, (_, _) => _syncTrip());
    _ref.listen(locationTrackerProvider, (_, _) => _syncTrip());
    _ref.listen(
      ringingLiveAlarmProvider,
      (_, a) => _syncRinging(a),
      fireImmediately: true,
    );
    _ref.listen(nextLiveAlarmProvider, (_, _) => _syncNextAlarm());
    // New language: show the same things in it.
    _ref.listen(notificationTextsProvider, (_, _) => _refresh());

    // "Next alarm" starts when the app goes to the background (and on the
    // next open while inside the window).
    final lifecycle = AppLifecycleListener(
      onHide: _syncNextAlarm,
      onResume: _syncNextAlarm,
    );

    // Android: a notification action changed prefs in another isolate.
    final port = ReceivePort();
    IsolateNameServer.removePortNameMapping(LiveCommandStore.changedPort);
    IsolateNameServer.registerPortWithName(
      port.sendPort,
      LiveCommandStore.changedPort,
    );
    final sub = port.listen((_) => _reloadFromPrefs());

    _ref.onDispose(() {
      lifecycle.dispose();
      sub.cancel();
      port.close();
      IsolateNameServer.removePortNameMapping(LiveCommandStore.changedPort);
    });
    scheduleMicrotask(_syncTrip);
  }

  Future<void> _reloadFromPrefs() async {
    await _ref.read(sharedPreferencesProvider).reload();
    _ref
      ..invalidate(stopwatchProvider)
      ..invalidate(locationAlarmsProvider);
  }

  /// Applies a button pressed on an activity or ongoing notification.
  Future<void> apply(LiveCommand c) async {
    switch (c.type) {
      case _ when c.isStopwatch:
        _ref.read(stopwatchProvider.notifier).applyCommand(c.type, c.at);
      case LiveCommand.stopTracking:
        if (c.id.isNotEmpty) {
          await _ref
              .read(locationAlarmsProvider.notifier)
              .setEnabled(c.id, false);
        }
      case LiveCommand.openMap:
        onLink?.call(
          c.id.isEmpty ? LiveLinks.locations : LiveLinks.location(c.id),
        );
      case LiveCommand.alarmStop ||
          LiveCommand.alarmSnooze ||
          LiveCommand.alarmSkipToday:
        _ref.read(liveAlarmCommandsProvider)(c);
      default:
        debugPrint('Unknown live command: $c');
    }
  }

  // MARK: Stopwatch

  void _syncStopwatch(StopwatchState? before, StopwatchState now) {
    if (now.atZero) {
      // Also clears one left over from an earlier run of the app.
      if (before == null || !before.atZero) {
        unawaited(_service.end(LiveKind.stopwatch));
      }
      return;
    }
    if (before == null || before.atZero) {
      unawaited(_service.startStopwatch(now));
    } else if (jsonEncode(before.toJson()) != jsonEncode(now.toJson())) {
      unawaited(_service.updateStopwatch(now));
    }
  }

  // MARK: On the way

  Map<String, double> _starts() {
    final raw = _ref
        .read(sharedPreferencesProvider)
        .getString(AppPrefKeys.liveTripStarts);
    if (raw == null) return {};
    try {
      return {
        for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
          e.key: (e.value as num).toDouble(),
      };
    } on Object {
      return {};
    }
  }

  void _saveStarts(Map<String, double> starts) {
    final prefs = _ref.read(sharedPreferencesProvider);
    if (starts.isEmpty) {
      prefs.remove(AppPrefKeys.liveTripStarts);
    } else {
      prefs.setString(AppPrefKeys.liveTripStarts, jsonEncode(starts));
    }
  }

  Future<void> _syncTrip() async {
    final on = _ref.read(activeLocationAlarmsProvider);
    if (on.isEmpty) {
      _saveStarts({});
      if (_tripId != null) {
        _tripId = null;
        await _service.end(LiveKind.trip);
      }
      return;
    }
    final tracking = _ref.read(locationTrackerProvider);
    final nearest = tracking.nearest(on);
    if (nearest == null) return; // No position yet.
    final (alarm, metres) = nearest;

    final starts = _starts()
      ..removeWhere((id, _) => !on.any((a) => a.id == id));
    final start = starts[alarm.id] ??= metres;
    _saveStarts(starts);

    final trip = LiveTrip(
      alarm: alarm,
      distance: metres,
      progress: start <= 0 ? 0 : (1 - metres / start).clamp(0.0, 1.0),
      etaMinutes: etaMinutes(metres, tracking.speed),
    );
    final now = AppUtils.now();
    if (_tripId != alarm.id) {
      _remember(alarm.id, now, metres);
      await _service.startTrip(trip);
      return;
    }
    final due =
        now.difference(_tripAt!) >= tripEvery ||
        (metres - _tripDistance!).abs() >= tripMetres;
    if (!due) return;
    _remember(alarm.id, now, metres);
    await _service.updateTrip(trip);
  }

  void _remember(String id, DateTime at, double metres) {
    _tripId = id;
    _tripAt = at;
    _tripDistance = metres;
  }

  // MARK: Alarms

  void _syncNextAlarm() {
    final a = _ref.read(nextLiveAlarmProvider);
    final now = AppUtils.now();
    final inWindow =
        a != null &&
        a.time.isAfter(now) &&
        a.time.difference(now) <= nextAlarmWindow &&
        _ref.read(ringingLiveAlarmProvider) == null;
    if (inWindow) {
      if (_nextShown?.id != a.id || _nextShown?.time != a.time) {
        _nextShown = a;
        unawaited(_service.startNextAlarm(a));
      }
    } else if (_nextShown != null) {
      _nextShown = null;
      unawaited(_service.end(LiveKind.nextAlarm));
    }
  }

  void _syncRinging(LiveAlarm? a) {
    if (a != null) {
      _ringingShown = a;
      _nextShown = null;
      unawaited(_service.alarmRinging(a));
    } else if (_ringingShown != null) {
      _ringingShown = null;
      unawaited(_service.end(LiveKind.ringing));
      _syncNextAlarm();
    }
  }

  /// Shows everything again (new language).
  void _refresh() {
    final s = _ref.read(stopwatchProvider);
    if (!s.atZero) unawaited(_service.updateStopwatch(s));
    _tripId = null;
    unawaited(_syncTrip());
    final ringing = _ringingShown;
    if (ringing != null) unawaited(_service.alarmRinging(ringing));
    final next = _nextShown;
    if (next != null) unawaited(_service.startNextAlarm(next));
  }
}

/// iOS: channel "its_time/live" (ios/Runner/LiveBridge.swift). Pulls the
/// commands queued by Live Activity buttons and the itstime:// link that
/// opened the app, at start, on resume and when native says so.
class LiveNativeBridge {
  LiveNativeBridge({required this.onCommand, required this.onLink});

  static const _channel = MethodChannel('its_time/live');

  final Future<void> Function(LiveCommand) onCommand;
  final void Function(String link) onLink;
  AppLifecycleListener? _lifecycle;

  void start() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'commandsQueued':
          await _drain();
        case 'urlWaiting':
          await _takeUrl();
      }
      return null;
    });
    _lifecycle = AppLifecycleListener(onResume: pull);
    unawaited(pull());
  }

  Future<void> pull() async {
    await _drain();
    await _takeUrl();
  }

  Future<void> _drain() async {
    try {
      final list = await _channel.invokeListMethod<Object?>('drainCommands');
      for (final m in list ?? const []) {
        if (m is Map) await onCommand(LiveCommand.fromMap(m));
      }
    } on Object catch (e, st) {
      AppLog.error('Live commands not read', e, st);
    }
  }

  Future<void> _takeUrl() async {
    try {
      final url = await _channel.invokeMethod<String>('takeUrl');
      if (url != null) onLink(url);
    } on Object catch (e, st) {
      AppLog.error('Live link not read', e, st);
    }
  }

  void dispose() => _lifecycle?.dispose();
}
