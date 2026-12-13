import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/stopwatch/stopwatch_controller.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/utils/locale_formats.dart';

/// The Live Activities (iPhone Dynamic Island and lock screen) and their
/// Android ongoing notifications. Design "Dynamic Island states" and
/// "Lock screen, Live Activity".
enum LiveKind {
  nextAlarm,
  ringing,
  stopwatch,
  trip;

  /// Our id for the activity (one of each kind at a time).
  String get activityId => 'its_time_$name';
}

/// An alarm as the activities show it. The Alarms feature maps its alarm
/// to this.
@immutable
class LiveAlarm {
  const LiveAlarm({
    required this.id,
    required this.time,
    this.label,
    this.repeatText = '',
  });

  final String id;

  /// When it rings next.
  final DateTime time;

  /// The alarm's name; "Wake up" when empty.
  final String? label;

  /// "Every day", "Weekdays"…; empty for a one-off.
  final String repeatText;
}

/// A location alarm on the way to it.
@immutable
class LiveTrip {
  const LiveTrip({
    required this.alarm,
    required this.distance,
    required this.progress,
    this.etaMinutes,
  });

  final LocationAlarm alarm;

  /// Metres to the place.
  final double distance;

  /// 0–1: 1 − distance ÷ the distance when the trip started.
  final double progress;
  final int? etaMinutes;
}

/// Starts, updates and ends the activities. iOS: Live Activities through
/// `live_activities`. Android: ongoing notifications.
abstract class LiveActivityService {
  Future<void> startNextAlarm(LiveAlarm alarm);
  Future<void> alarmRinging(LiveAlarm alarm);
  Future<void> startStopwatch(StopwatchState state);
  Future<void> updateStopwatch(StopwatchState state);
  Future<void> startTrip(LiveTrip trip);
  Future<void> updateTrip(LiveTrip trip);
  Future<void> end(LiveKind kind);
}

/// Tests, and platforms without either.
class NoopLiveActivityService implements LiveActivityService {
  const NoopLiveActivityService();

  @override
  Future<void> startNextAlarm(LiveAlarm alarm) async {}
  @override
  Future<void> alarmRinging(LiveAlarm alarm) async {}
  @override
  Future<void> startStopwatch(StopwatchState state) async {}
  @override
  Future<void> updateStopwatch(StopwatchState state) async {}
  @override
  Future<void> startTrip(LiveTrip trip) async {}
  @override
  Future<void> updateTrip(LiveTrip trip) async {}
  @override
  Future<void> end(LiveKind kind) async {}
}

/// Overridden in main with the platform's service.
final liveActivityServiceProvider = Provider<LiveActivityService>(
  (ref) => const NoopLiveActivityService(),
);

/// Links an activity or ongoing notification opens (the `itstime` scheme).
abstract final class LiveLinks {
  static const stopwatch = 'itstime://stopwatch';
  static const locations = 'itstime://location';
  static const alarms = 'itstime://alarms';

  /// The picker centred on location alarm [id].
  static String location(String id) => '$locations/$id';

  /// The id in `itstime://location/<id>`; empty when there is none.
  static String idOf(String? link) {
    final segments = Uri.tryParse(link ?? '')?.pathSegments ?? const [];
    return segments.isEmpty ? '' : segments.first;
  }
}

/// What each activity shows, in the app's language. The widget extension
/// reads these keys (ios/ItsTimeWidgets/LiveData.swift).
abstract final class LivePayloads {
  static const _lapSentinel = 987654321;

  static String _header(NotificationTexts t, String what) =>
      '${t.l10n.appName} · $what';

  static Map<String, dynamic> stopwatch(StopwatchState s, NotificationTexts t) {
    final l10n = t.l10n;
    final start = s.startedAt?.subtract(s.accumulated);
    return {
      'kind': LiveKind.stopwatch.name,
      'header': _header(t, l10n.stopwatch),
      'appName': l10n.appName,
      'running': s.running,
      // The run's start as if it never paused: iOS counts from it.
      'startEpoch': (start?.millisecondsSinceEpoch ?? 0) / 1000,
      'elapsedMs': s.accumulated.inMilliseconds,
      'lap': s.currentLapNumber,
      'stopwatchTitle': l10n.stopwatch,
      'lapFormat': l10n.lapN(_lapSentinel).replaceAll('$_lapSentinel', '{n}'),
      'runningText': l10n.stopwatchRunning,
      'pausedText': l10n.stopwatchPaused,
      'lapText': l10n.lap,
      'pauseText': l10n.pause,
      'resumeText': l10n.resume,
    };
  }

  /// "1.2 km".
  static String distance(NotificationTexts t, double metres) =>
      LocaleFormats.distance(t.l10n, t.code, metres);

  /// "about 6 min", or empty while not moving.
  static String eta(NotificationTexts t, int? minutes) =>
      minutes == null ? '' : t.l10n.aboutMinutes(minutes);

  /// "Rings at 300 m · about 6 min".
  static String tripSubtitle(NotificationTexts t, LiveTrip trip) {
    final rings = t.l10n.ringsAtRadius(
      distance(t, trip.alarm.radius.toDouble()),
    );
    final eta = LivePayloads.eta(t, trip.etaMinutes);
    return eta.isEmpty ? rings : '$rings · $eta';
  }

  static Map<String, dynamic> trip(LiveTrip trip, NotificationTexts t) {
    final l10n = t.l10n;
    return {
      'kind': LiveKind.trip.name,
      'header': _header(t, l10n.locationAlarm),
      'appName': l10n.appName,
      'alarmId': trip.alarm.id,
      'placeName': trip.alarm.name,
      'distanceMeters': trip.distance,
      'radiusMeters': trip.alarm.radius,
      'distanceText': distance(t, trip.distance),
      'etaText': eta(t, trip.etaMinutes),
      'progress': trip.progress.clamp(0.0, 1.0),
      'subtitle': tripSubtitle(t, trip),
      'ringsAwayText': l10n.ringsWhenAway(
        distance(t, trip.alarm.radius.toDouble()),
      ),
      'kindLabel': l10n.locationAlarm,
      'onText': l10n.liveOn,
      'openMapText': l10n.openMap,
      'stopTrackingText': l10n.stopTracking,
    };
  }

  static Map<String, dynamic> alarm(
    LiveAlarm a,
    NotificationTexts t, {
    required bool ringing,
  }) {
    final l10n = t.l10n;
    final time = LocaleFormats.timeFor(l10n, t.code, a.time, use24h: t.use24h);
    return {
      'kind': (ringing ? LiveKind.ringing : LiveKind.nextAlarm).name,
      'header': _header(t, l10n.alarm),
      'appName': l10n.appName,
      'alarmId': a.id,
      'alarmEpoch': a.time.millisecondsSinceEpoch / 1000,
      'label': t.alarmTitle(a.label),
      'timeShort': time.digits,
      'timeFull': time.text,
      'repeatText': a.repeatText,
      'kindLabel': '${l10n.alarm} · ${l10n.appName}',
      'snoozeText': l10n.snoozeFor(5),
      'stopText': l10n.stop,
      'turnOffText': l10n.turnOffToday,
    };
  }
}
