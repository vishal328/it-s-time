import 'package:its_time/modules/stopwatch/stopwatch_controller.dart';
import 'package:its_time/services/live_activity/live_activity_service.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:live_activities/live_activities.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Live Activities on iPhone (iOS 16.1+), drawn by the ItsTimeWidgets
/// extension. One activity per [LiveKind], under our own id, so "start"
/// and "update" are the same call.
///
/// A Live Activity can only be started while the app is in front; a start
/// from the background fails quietly. iOS ends it after 8 hours.
class IosLiveActivityService implements LiveActivityService {
  IosLiveActivityService(this._texts, {LiveActivities? plugin})
    : _plugin = plugin ?? LiveActivities();

  /// Must match ios/Shared/LiveActivityShared.swift and both targets'
  /// entitlements.
  static const appGroup = 'group.com.its.time';

  final NotificationTexts Function() _texts;
  final LiveActivities _plugin;
  Future<bool>? _ready;

  Future<bool> _init() => _ready ??= () async {
    try {
      await _plugin.init(appGroupId: appGroup);
      return await _plugin.areActivitiesEnabled();
    } on Object catch (e) {
      AppLog.info('Live Activities unavailable: $e');
      return false;
    }
  }();

  Future<void> _show(LiveKind kind, Map<String, dynamic> data) async {
    if (!await _init()) return;
    try {
      await _plugin.createOrUpdateActivity(
        kind.activityId,
        data,
        // Keep it when the app is closed: that's when it matters most.
        removeWhenAppIsKilled: false,
        iOSEnableRemoteUpdates: false,
        relevanceScore: switch (kind) {
          LiveKind.ringing => 100,
          LiveKind.trip => 60,
          LiveKind.stopwatch => 50,
          LiveKind.nextAlarm => 10,
        },
      );
    } on Object catch (e, st) {
      // Not allowed now (app in the background, activities off, limit).
      AppLog.error('Live Activity ${kind.name} not shown', e, st);
    }
  }

  @override
  Future<void> startNextAlarm(LiveAlarm alarm) => _show(
    LiveKind.nextAlarm,
    LivePayloads.alarm(alarm, _texts(), ringing: false),
  );

  @override
  Future<void> alarmRinging(LiveAlarm alarm) async {
    await end(LiveKind.nextAlarm);
    await _show(
      LiveKind.ringing,
      LivePayloads.alarm(alarm, _texts(), ringing: true),
    );
  }

  @override
  Future<void> startStopwatch(StopwatchState state) => updateStopwatch(state);

  @override
  Future<void> updateStopwatch(StopwatchState state) =>
      _show(LiveKind.stopwatch, LivePayloads.stopwatch(state, _texts()));

  @override
  Future<void> startTrip(LiveTrip trip) => updateTrip(trip);

  @override
  Future<void> updateTrip(LiveTrip trip) =>
      _show(LiveKind.trip, LivePayloads.trip(trip, _texts()));

  @override
  Future<void> end(LiveKind kind) async {
    if (!await _init()) return;
    try {
      await _plugin.endActivity(kind.activityId);
    } on Object catch (e, st) {
      AppLog.error('Live Activity ${kind.name} not ended', e, st);
    }
  }
}
