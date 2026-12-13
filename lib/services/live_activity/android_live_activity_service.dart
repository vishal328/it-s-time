import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:its_time/modules/stopwatch/stopwatch_controller.dart';
import 'package:its_time/services/live_activity/live_activity_service.dart';
import 'package:its_time/services/live_activity/live_commands.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Android has no Dynamic Island: the same information goes into ongoing
/// notifications, which also show on the lock screen (public visibility).
///
/// - Stopwatch: the system ticks the time (chronometer from the start).
///   Actions Lap, Pause / Resume, Reset.
/// - On the way: progress bar; actions Open map, Stop tracking. It uses the
///   location service's notification id and channel, so it *becomes* the
///   foreground-service notification instead of adding a second one.
///
/// Alarms ring with their own full-screen notification (Alarms feature);
/// nothing to add here.
class AndroidLiveActivityService implements LiveActivityService {
  AndroidLiveActivityService(
    this._texts, {
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final NotificationTexts Function() _texts;
  final FlutterLocalNotificationsPlugin _plugin;

  static const _primary = Color(0xFF2563EB);
  static const _icon = 'ic_notification';
  static const _stopwatchChannel = 'ongoing';

  /// geolocator's foreground-service channel.
  static const _tripChannel = 'geolocator_channel_01';

  Future<void> _show(
    int id,
    String title,
    String body,
    AndroidNotificationDetails d,
    String payload,
  ) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: NotificationDetails(android: d),
      );
    } on Object catch (e, st) {
      // Notifications off (Android 13+ permission) or not set up yet.
      AppLog.error('Ongoing notification not shown', e, st);
    }
  }

  /// Title and body of the stopwatch notification (tests use these).
  static (String, String) stopwatchTexts(
    StopwatchState s,
    NotificationTexts t,
  ) {
    final l10n = t.l10n;
    final lap = l10n.lapN(s.currentLapNumber);
    return s.running
        ? (l10n.stopwatchRunning, lap)
        : (l10n.stopwatchPaused, '${formatStopwatch(s.elapsed())} · $lap');
  }

  @override
  Future<void> startStopwatch(StopwatchState state) => updateStopwatch(state);

  @override
  Future<void> updateStopwatch(StopwatchState s) async {
    final t = _texts();
    final l10n = t.l10n;
    final (title, body) = stopwatchTexts(s, t);
    final start = s.startedAt?.subtract(s.accumulated);
    await _show(
      NotificationIds.stopwatchOngoing,
      title,
      body,
      AndroidNotificationDetails(
        _stopwatchChannel,
        l10n.stopwatch,
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        silent: true,
        category: AndroidNotificationCategory.stopwatch,
        visibility: NotificationVisibility.public,
        color: _primary,
        icon: _icon,
        usesChronometer: s.running,
        chronometerCountDown: false,
        showWhen: s.running,
        when: start?.millisecondsSinceEpoch,
        actions: [
          if (s.running)
            AndroidNotificationAction(
              LiveCommand.lap,
              l10n.lap,
              cancelNotification: false,
            ),
          if (s.running)
            AndroidNotificationAction(
              LiveCommand.pause,
              l10n.pause,
              cancelNotification: false,
            )
          else
            AndroidNotificationAction(
              LiveCommand.resume,
              l10n.resume,
              cancelNotification: false,
            ),
          AndroidNotificationAction(
            LiveCommand.reset,
            l10n.reset,
            cancelNotification: false,
          ),
        ],
      ),
      LiveLinks.stopwatch,
    );
  }

  @override
  Future<void> startTrip(LiveTrip trip) => updateTrip(trip);

  @override
  Future<void> updateTrip(LiveTrip trip) async {
    final t = _texts();
    final l10n = t.l10n;
    await _show(
      NotificationIds.tripOngoing,
      trip.alarm.name,
      '${LivePayloads.distance(t, trip.distance)} · ${LivePayloads.tripSubtitle(t, trip)}',
      AndroidNotificationDetails(
        _tripChannel,
        l10n.locationAlarms,
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        silent: true,
        category: AndroidNotificationCategory.navigation,
        visibility: NotificationVisibility.public,
        color: _primary,
        icon: _icon,
        subText: l10n.locationAlarm,
        showProgress: true,
        maxProgress: 100,
        progress: (trip.progress.clamp(0.0, 1.0) * 100).round(),
        actions: [
          AndroidNotificationAction(
            LiveCommand.openMap,
            l10n.openMap,
            showsUserInterface: true,
          ),
          AndroidNotificationAction(
            LiveCommand.stopTracking,
            l10n.stopTracking,
          ),
        ],
      ),
      LiveLinks.location(trip.alarm.id),
    );
  }

  @override
  Future<void> startNextAlarm(LiveAlarm alarm) async {}

  @override
  Future<void> alarmRinging(LiveAlarm alarm) async {}

  @override
  Future<void> end(LiveKind kind) async {
    final id = switch (kind) {
      LiveKind.stopwatch => NotificationIds.stopwatchOngoing,
      LiveKind.trip => NotificationIds.tripOngoing,
      LiveKind.nextAlarm || LiveKind.ringing => null,
    };
    if (id == null) return;
    try {
      await _plugin.cancel(id: id);
    } on Object catch (e, st) {
      AppLog.error('Ongoing notification not cancelled', e, st);
    }
  }
}
