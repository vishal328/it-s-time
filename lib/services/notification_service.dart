import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_actions.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/services/live_activity/android_live_activity_service.dart';
import 'package:its_time/services/live_activity/live_activity_service.dart';
import 'package:its_time/services/live_activity/live_commands.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Mark done / Snooze tapped while the app is in the background or closed.
/// Runs in its own isolate: no providers, so it works on prefs directly
/// and then tells an open app to reload.
@pragma('vm:entry-point')
Future<void> onReminderActionInBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final service = NotificationService.instance;
  final texts = NotificationTexts.fromPrefs(prefs);
  await service.init(texts: texts);
  if (LiveCommand.isLive(response.actionId)) {
    await _applyLiveActionInBackground(prefs, texts, response);
    return;
  }
  await ReminderActions.handle(
    prefs: prefs,
    actionId: response.actionId,
    reminderId: response.payload,
    scheduler: service,
    now: DateTime.now(),
  );
  IsolateNameServer.lookupPortByName(ReminderStore.changedPort)?.send(null);
}

/// Lap / Pause / Resume / Reset and Stop tracking on an ongoing
/// notification (Android): change prefs, redraw the notification, and tell
/// an open app to reload.
Future<void> _applyLiveActionInBackground(
  SharedPreferences prefs,
  NotificationTexts texts,
  NotificationResponse response,
) async {
  final command = LiveCommand(
    response.actionId!,
    id: LiveLinks.idOf(response.payload),
    at: DateTime.now(),
  );
  final live = AndroidLiveActivityService(() => texts);
  if (command.isStopwatch) {
    final s = await LiveCommandStore.applyStopwatch(prefs, command);
    await (s.atZero ? live.end(LiveKind.stopwatch) : live.updateStopwatch(s));
  } else if (command.type == LiveCommand.stopTracking) {
    await LiveCommandStore.stopTracking(prefs, command.id);
    await live.end(LiveKind.trip);
  }
  IsolateNameServer.lookupPortByName(LiveCommandStore.changedPort)?.send(null);
}

/// Local notifications for reminders (flutter_local_notifications).
class NotificationService
    implements ReminderScheduler, TaskScheduler, LocationRinger {
  NotificationService._();

  static final instance = NotificationService._();

  static const _channelId = 'reminders';

  /// Payload prefix of a planner task's "Remind me".
  static const taskPayloadPrefix = 'task:';

  /// Payload prefix of a location alarm that rang.
  static const locationPayloadPrefix = 'location:';
  static const _accent = Color(0xFF2563EB);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Texts from [init], for channel names.
  NotificationTexts? _channelNames;

  /// Called with the reminder id when a notification body is tapped.
  void Function(String? reminderId)? onOpen;

  /// Sets up time zones, the channel and the actions. Safe to call twice.
  /// [onOpen] handles a tap on the body; [onAction] handles Mark done /
  /// Snooze tapped while the app is in front.
  Future<void> init({
    required NotificationTexts texts,
    void Function(String? reminderId)? onOpen,
    Future<void> Function(NotificationResponse)? onAction,
  }) async {
    if (onOpen != null) this.onOpen = onOpen;
    _channelNames = texts;
    if (_ready) return;
    tz.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object {
      // Unknown zone name: tz.local stays UTC, times are still converted
      // from the phone's DateTime below.
    }
    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          // The permissions step of the first run asks.
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            DarwinNotificationCategory(
              ReminderActions.category,
              actions: [
                DarwinNotificationAction.plain(
                  ReminderActions.done,
                  texts.markDone,
                ),
                DarwinNotificationAction.plain(
                  ReminderActions.snooze,
                  texts.snoozeAction(ReminderActions.snoozeMinutes),
                ),
              ],
            ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (response) async {
        if (response.actionId == null) {
          this.onOpen?.call(response.payload);
        } else {
          await onAction?.call(response);
        }
      },
      onDidReceiveBackgroundNotificationResponse: onReminderActionInBackground,
    );
    _ready = true;
  }

  /// The notification that opened the app, if one did (cold start).
  Future<NotificationResponse?> launchResponse() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    return details?.didNotificationLaunchApp == true
        ? details!.notificationResponse
        : null;
  }

  NotificationDetails _details(NotificationTexts texts) => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      texts.l10n.reminders,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      color: _accent,
      actions: [
        AndroidNotificationAction(ReminderActions.done, texts.markDone),
        AndroidNotificationAction(
          ReminderActions.snooze,
          texts.snoozeAction(ReminderActions.snoozeMinutes),
        ),
      ],
    ),
    iOS: const DarwinNotificationDetails(
      categoryIdentifier: ReminderActions.category,
    ),
  );

  Future<void> _zoned(
    int id,
    Reminder r,
    DateTime at,
    NotificationTexts texts, {
    DateTimeComponents? repeat,
  }) async {
    Future<void> go(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id: id,
      title: r.title,
      body: r.details.isEmpty ? texts.reminderTitle : r.details,
      payload: r.id,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details(texts),
      androidScheduleMode: mode,
      matchDateTimeComponents: repeat,
    );
    try {
      await go(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException catch (e) {
      // Exact alarms not allowed (Android 14+ setting): ring a little
      // late rather than not at all.
      debugPrint('Exact reminder not allowed, using inexact: ${e.code}');
      await go(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  @override
  Future<void> schedule(Reminder r, NotificationTexts texts) async {
    final now = DateTime.now();
    final at = r.nextOccurrence(now);
    if (r.done || at.isBefore(now)) {
      await cancel(r);
      return;
    }
    await _zoned(
      r.notificationId,
      r,
      at,
      texts,
      repeat: switch (r.repeat) {
        ReminderRepeat.once => null,
        ReminderRepeat.daily => DateTimeComponents.time,
        ReminderRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
      },
    );
  }

  @override
  Future<void> cancel(Reminder r) async {
    await _plugin.cancel(id: r.notificationId);
    await _plugin.cancel(id: NotificationIds.snoozeOf(r.notificationId));
  }

  @override
  Future<void> snooze(Reminder r, DateTime at, NotificationTexts texts) =>
      _zoned(NotificationIds.snoozeOf(r.notificationId), r, at, texts);

  /// Planner "Remind me": title, then "Starts at 4:00 PM". No actions;
  /// a tap opens the planner.
  @override
  Future<void> scheduleTask(PlannerTask task, NotificationTexts texts) async {
    final at = task.remindAt;
    if (task.done || at == null || !at.isAfter(DateTime.now())) {
      await cancelTask(task);
      return;
    }
    final start = texts.time(task.start!);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        texts.l10n.reminders,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        color: _accent,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    Future<void> go(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id: task.notificationId,
      title: task.title,
      body: texts.l10n.taskStartsAt(start),
      payload: '$taskPayloadPrefix${task.id}',
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: details,
      androidScheduleMode: mode,
    );
    try {
      await go(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException {
      await go(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  @override
  Future<void> cancelTask(PlannerTask task) =>
      _plugin.cancel(id: task.notificationId);

  /// Location alarm: "You've arrived!" and the place, at alarm importance.
  /// A tap opens the arrival screen. (The Alarms feature adds the ringing
  /// sound and the lock screen.)
  @override
  Future<void> ring(LocationAlarm alarm, String title, String body) =>
      _plugin.show(
        id: alarm.notificationId,
        title: title,
        body: body,
        payload: '$locationPayloadPrefix${alarm.id}',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'location_alarms',
            _channelNames?.l10n.locationAlarms ?? 'Location alarms',
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            visibility: NotificationVisibility.public,
            color: _accent,
          ),
          iOS: const DarwinNotificationDetails(
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
      );

  @override
  Future<void> stop(LocationAlarm alarm) =>
      _plugin.cancel(id: alarm.notificationId);
}
