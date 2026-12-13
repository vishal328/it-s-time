import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/goals/goal.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/services/telemetry/telemetry.dart';

/// Every analytics event the app sends, in one place, so names and
/// parameters stay consistent and reviewable.
///
/// Parameters describe kinds, counts and flags. They never carry text the
/// user typed (labels, notes, titles), names, places or file names.
abstract final class Analytics {
  // ---------------------------------------------------------------- Setup

  static void onboardingCompleted({required String language}) =>
      Telemetry.event('onboarding_completed', {'language': language});

  static void languageChanged(String language) {
    Telemetry.event('language_changed', {'language': language});
    Telemetry.userProperty('app_language', language);
  }

  static void themeChanged(String theme) {
    Telemetry.event('theme_changed', {'theme': theme});
    Telemetry.userProperty('theme_mode', theme);
  }

  static void avatarChosen(String kind) =>
      Telemetry.event('avatar_chosen', {'kind': kind});

  static void permissionResult(String permission, {required bool granted}) =>
      Telemetry.event('permission_result', {
        'permission': permission,
        'granted': granted,
      });

  static void notificationSetting(String kind, {required bool on}) =>
      Telemetry.event('notification_setting', {'kind': kind, 'on': on});

  static void rateAppTapped() => Telemetry.event('rate_app_tapped');

  static void privacyPolicyOpened() => Telemetry.event('privacy_opened');

  // --------------------------------------------------------------- Alarms

  static Map<String, Object?> _alarm(AlarmItem a) => {
    'repeats': a.repeats,
    'days': a.days.length,
    'sound': a.soundKind.name,
    'fade_in': a.fadeIn,
    'vibrate': a.vibrate,
    'snooze_min': a.snoozeMinutes,
    'has_label': a.label.trim().isNotEmpty,
  };

  static void alarmCreated(AlarmItem a) =>
      Telemetry.event('alarm_created', _alarm(a));

  static void alarmUpdated(AlarmItem a) =>
      Telemetry.event('alarm_updated', _alarm(a));

  static void alarmDeleted() => Telemetry.event('alarm_deleted');

  static void alarmToggled({required bool on}) =>
      Telemetry.event('alarm_toggled', {'on': on});

  static void alarmStopped({required bool repeats}) =>
      Telemetry.event('alarm_stopped', {'repeats': repeats});

  static void alarmSnoozed(int minutes) =>
      Telemetry.event('alarm_snoozed', {'minutes': minutes});

  static void alarmSkipped() => Telemetry.event('alarm_skipped');

  /// [source]: `library` (in-app list) or `files` (file picker).
  static void songChosen(String source) =>
      Telemetry.event('alarm_song_chosen', {'source': source});

  /// [result]: granted, denied or blocked.
  static void musicAccess(String result) =>
      Telemetry.event('music_access', {'result': result});

  // ------------------------------------------------------------ Reminders

  static void reminderCreated(Reminder r) =>
      Telemetry.event('reminder_created', {
        'repeat': r.repeat.name,
        'has_details': r.details.trim().isNotEmpty,
        'from_goal': r.goalId != null,
      });

  static void reminderCompleted({required bool repeats}) =>
      Telemetry.event('reminder_completed', {'repeats': repeats});

  static void reminderDeleted() => Telemetry.event('reminder_deleted');

  // ---------------------------------------------------------------- Notes

  static void noteCreated() => Telemetry.event('note_created');

  static void noteDeleted() => Telemetry.event('note_deleted');

  static void notePinned({required bool pinned}) =>
      Telemetry.event('note_pinned', {'pinned': pinned});

  // -------------------------------------------------------------- Planner

  static void taskCreated(PlannerTask t) => Telemetry.event('task_created', {
    'scheduled': t.start != null,
    'remind': t.remindBefore != null,
    'steps': t.steps.length,
    'priority': t.priority.name,
    'from_goal': t.goalId != null,
  });

  static void taskCompleted() => Telemetry.event('task_completed');

  static void taskDeleted() => Telemetry.event('task_deleted');

  // ---------------------------------------------------------------- Goals

  static void goalCreated(Goal g) =>
      Telemetry.event('goal_created', {'kind': g.kind.name});

  static void goalDeleted() => Telemetry.event('goal_deleted');

  static void goalCheckIn(Goal g) =>
      Telemetry.event('goal_check_in', {'kind': g.kind.name});

  // ------------------------------------------------------- Location alarms

  static Map<String, Object?> _place(LocationAlarm a) => {
    'trigger': a.trigger.name,
    'repeat': a.repeat.name,
    'radius_m': a.radius,
  };

  static void locationAlarmCreated(LocationAlarm a) =>
      Telemetry.event('location_alarm_created', _place(a));

  static void locationAlarmDeleted() =>
      Telemetry.event('location_alarm_deleted');

  static void locationAlarmToggled({required bool on}) =>
      Telemetry.event('location_alarm_toggled', {'on': on});

  static void locationAlarmRang(LocationAlarm a) =>
      Telemetry.event('location_alarm_rang', _place(a));

  // ------------------------------------------------------------ Stopwatch

  static void stopwatchStarted() => Telemetry.event('stopwatch_started');

  static void stopwatchLap(int lap) =>
      Telemetry.event('stopwatch_lap', {'lap': lap});

  static void stopwatchReset() => Telemetry.event('stopwatch_reset');
}
