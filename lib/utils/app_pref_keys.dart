import 'package:its_time/constant/constant.dart';

class AppPrefKeys {
  static const authToken = "${Constant.appName}_AuthToken";
  static const fcmToken = "${Constant.appName}_FcmToken";

  /// ---------------- Profile and first run ---------------- ///
  static const firstRunDone = "first_run_done";
  static const locale = "locale";
  static const themeMode = "theme_mode";
  static const userName = "user_name";
  static const avatarKind = "avatar_kind";
  static const avatarBuddy = "avatar_buddy";
  static const avatarPhotoPath = "avatar_photo_path";

  /// ---------------- Settings ---------------- ///
  static const notifEnabled = "notif_enabled";
  static const notifReminders = "notif_reminders";
  static const notifGoals = "notif_goals";

  /// ---------------- Features ---------------- ///
  static const notes = "notes";
  static const stopwatch = "stopwatch";
  static const reminders = "reminders";
  static const plannerTasks = "planner_tasks";
  static const goals = "goals";
  static const goalCheckIns = "goal_checkins";
  static const locationAlarms = "location_alarms";
  static const alarms = "alarms";

  /// Songs picked for alarms, newest first.
  static const alarmRecentSongs = "alarm_recent_songs";

  /// Distance to each location alarm when its "On the way" activity began.
  static const liveTripStarts = "live_trip_starts";

  // Cloud backup (Firestore).
  static const cloudBackupEnabled = 'cloud_backup_enabled';
  static const cloudSynced = 'cloud_synced_v1';
  static const cloudRestoreChecked = 'cloud_restore_checked';
  static const cloudUserFingerprint = 'cloud_user_fp';
  static const cloudAvatarFingerprint = 'cloud_avatar_fp';
  static const cloudAvatarUrl = 'cloud_avatar_url';
  static const supportId = 'support_id';
  static const cloudDeviceId = 'cloud_device_id';
  static const cloudCreatedAt = 'cloud_created_at';
}
