import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:its_time/services/telemetry/analytics.dart';

/// Opened by Settings → Privacy policy.
// TODO(privacy): replace with the real policy page before release.
const privacyPolicyUrl = 'https://example.com/its-time/privacy';

/// The Notifications switches in Settings. Alarms never look at these:
/// they always ring.
@immutable
class NotificationSettings {
  const NotificationSettings({
    this.enabled = true,
    this.reminders = true,
    this.goals = false,
  });

  /// Read straight from prefs (also from the background isolate).
  factory NotificationSettings.fromPrefs(SharedPreferences p) =>
      NotificationSettings(
        enabled: p.getBool(AppPrefKeys.notifEnabled) ?? true,
        reminders: p.getBool(AppPrefKeys.notifReminders) ?? true,
        goals: p.getBool(AppPrefKeys.notifGoals) ?? false,
      );

  /// Master switch: reminders, goal nudges and tips.
  final bool enabled;

  /// Reminder notifications: reminders, the ones a goal keeps ("Remind
  /// me", set by the user) and planner tasks' "Remind me".
  final bool reminders;

  /// App-sent goal nudges. Nothing sends them yet; the choice is saved for
  /// when they land.
  final bool goals;

  /// Whether reminder notifications may be on the schedule.
  bool get allowsReminders => enabled && reminders;

  /// Whether goal nudges may be sent.
  bool get allowsGoalNudges => enabled && goals;

  NotificationSettings copyWith({
    bool? enabled,
    bool? reminders,
    bool? goals,
  }) => NotificationSettings(
    enabled: enabled ?? this.enabled,
    reminders: reminders ?? this.reminders,
    goals: goals ?? this.goals,
  );

  @override
  bool operator ==(Object other) =>
      other is NotificationSettings &&
      other.enabled == enabled &&
      other.reminders == reminders &&
      other.goals == goals;

  @override
  int get hashCode => Object.hash(enabled, reminders, goals);
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsController, NotificationSettings>(
      NotificationSettingsController.new,
    );

/// Saved in shared preferences. Reminders and planner tasks listen and
/// cancel or re-schedule their notifications (their data is kept).
class NotificationSettingsController extends Notifier<NotificationSettings> {
  @override
  NotificationSettings build() {
    return NotificationSettings.fromPrefs(ref.watch(sharedPreferencesProvider));
  }

  Future<void> setEnabled(bool v) {
    Analytics.notificationSetting('all', on: v);
    return _set(state.copyWith(enabled: v));
  }

  Future<void> setReminders(bool v) {
    Analytics.notificationSetting('reminders', on: v);
    return _set(state.copyWith(reminders: v));
  }

  Future<void> setGoals(bool v) {
    Analytics.notificationSetting('goals', on: v);
    return _set(state.copyWith(goals: v));
  }

  Future<void> _set(NotificationSettings next) async {
    state = next;
    final p = ref.read(sharedPreferencesProvider);
    await p.setBool(AppPrefKeys.notifEnabled, next.enabled);
    await p.setBool(AppPrefKeys.notifReminders, next.reminders);
    await p.setBool(AppPrefKeys.notifGoals, next.goals);
  }
}

enum NotificationPermission { granted, denied, permanentlyDenied }

/// Phone features Settings uses. Tests swap in a fake.
abstract interface class SettingsPlatform {
  /// Asks for the notification permission if needed.
  Future<NotificationPermission> requestNotifications();

  Future<void> openAppSettings();

  /// The in-app review sheet, or the store page when it isn't available.
  Future<void> rateApp();

  Future<void> openPrivacyPolicy();

  /// e.g. "1.0.0".
  Future<String> version();
}

class DeviceSettingsPlatform implements SettingsPlatform {
  const DeviceSettingsPlatform();

  @override
  Future<NotificationPermission> requestNotifications() async {
    try {
      var status = await Permission.notification.status;
      if (status.isGranted || status.isLimited || status.isProvisional) {
        return NotificationPermission.granted;
      }
      if (!status.isPermanentlyDenied) {
        status = await Permission.notification.request();
      }
      if (status.isGranted || status.isLimited || status.isProvisional) {
        return NotificationPermission.granted;
      }
      return status.isPermanentlyDenied
          ? NotificationPermission.permanentlyDenied
          : NotificationPermission.denied;
    } catch (_) {
      return NotificationPermission.granted;
    }
  }

  @override
  Future<void> openAppSettings() async {
    try {
      await ph.openAppSettings();
    } catch (_) {}
  }

  @override
  Future<void> rateApp() async {
    Analytics.rateAppTapped();
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable()) {
        await review.requestReview();
      } else {
        await review.openStoreListing();
      }
    } catch (_) {}
  }

  @override
  Future<void> openPrivacyPolicy() async {
    Analytics.privacyPolicyOpened();
    try {
      await launchUrl(
        Uri.parse(privacyPolicyUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
  }

  @override
  Future<String> version() async {
    try {
      return (await PackageInfo.fromPlatform()).version;
    } catch (_) {
      return '1.0.0';
    }
  }
}

final settingsPlatformProvider = Provider<SettingsPlatform>(
  (ref) => const DeviceSettingsPlatform(),
);

final appVersionProvider = FutureProvider<String>(
  (ref) => ref.watch(settingsPlatformProvider).version(),
);
