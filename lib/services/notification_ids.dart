/// OS notification ids, split into ranges so features never clash.
///
/// | Range                 | Use                          |
/// |-----------------------|------------------------------|
/// | 1 – 99 999            | Reminders                    |
/// | 100 000 – 199 999     | Snoozed reminders            |
/// | 200 000 – 299 999     | Alarms (`alarm` plugin)      |
/// | 300 000 – 399 999     | Location alarm arrivals      |
/// | 400 000 – 499 999     | Planner task "Remind me"     |
/// | 900 000 +             | Ongoing (stopwatch, tracking)|
/// | 75 415                | On the way (location service)|
abstract final class NotificationIds {
  static const reminderMin = 1;
  static const reminderMax = 99999;

  /// Added to a reminder's id for its one-off snoozed copy.
  static const snoozeOffset = 100000;

  static const alarmBase = 200000;
  static const alarmMax = 299999;
  static const locationAlarmMin = 300000;
  static const locationAlarmMax = 399999;
  static const taskMin = 400000;
  static const taskMax = 499999;
  static const ongoingBase = 900000;

  /// Stopwatch ongoing notification.
  static const stopwatchOngoing = ongoingBase + 1;

  /// "On the way": the location service's own foreground notification id
  /// (geolocator_android `ONGOING_NOTIFICATION_ID`), so posting it replaces
  /// that notification's content instead of adding a second one.
  static const tripOngoing = 75415;

  static int snoozeOf(int reminderId) => reminderId + snoozeOffset;

  /// Next free reminder id after [used], wrapping inside the range.
  static int nextReminderId(Iterable<int> used) =>
      _next(used, reminderMin, reminderMax);

  /// Next free location alarm id after [used].
  static int nextLocationAlarmId(Iterable<int> used) =>
      _next(used, locationAlarmMin, locationAlarmMax);

  /// Next free alarm id after [used].
  static int nextAlarmId(Iterable<int> used) =>
      _next(used, alarmBase, alarmMax);

  static bool isAlarm(int id) => id >= alarmBase && id <= alarmMax;

  /// Next free planner task id after [used].
  static int nextTaskId(Iterable<int> used) => _next(used, taskMin, taskMax);

  static int _next(Iterable<int> used, int min, int max) {
    final taken = used.where((id) => id >= min && id <= max).toSet();
    var id = taken.isEmpty ? min : taken.reduce((a, b) => a > b ? a : b) + 1;
    for (var i = 0; i <= max - min; i++) {
      if (id > max) id = min;
      if (!taken.contains(id)) return id;
      id++;
    }
    throw StateError('No free notification id in $min–$max');
  }
}
