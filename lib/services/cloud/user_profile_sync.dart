import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/alarms/alarm_sound_library.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/notes/note_repository.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/services/cloud/cloud_store.dart';
import 'package:its_time/services/cloud/cloud_sync.dart';
import 'package:its_time/services/cloud/support_id.dart';
import 'package:its_time/services/locale_service.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/settings_service.dart';
import 'package:its_time/services/telemetry/app_log.dart';
import 'package:its_time/services/telemetry/telemetry.dart';
import 'package:its_time/services/weather_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

final userProfileSyncProvider = Provider<UserProfileSync>((ref) {
  final sync = UserProfileSync(ref);
  ref.onDispose(sync._dispose);
  return sync;
});

/// Keeps `users/{uid}` up to date: profile (name, picture), city-level
/// location, device, app settings, permissions and item counts. Support
/// finds a user by the Support ID stored here.
///
/// Written on app open and resume (at most every 15 min unless something
/// changed) and soon after the profile, settings or counts change.
class UserProfileSync {
  UserProfileSync(this._ref);

  final Ref _ref;

  static const _minGap = Duration(minutes: 15);

  Timer? _timer;
  DateTime? _lastWrite;
  bool _running = false;
  Map<String, Object?>? _device;
  AppLifecycleListener? _life;
  final _subs = <ProviderSubscription<Object?>>[];

  CloudStore get _store => _ref.read(cloudStoreProvider);

  Future<void> start() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    Telemetry.userId(SupportId.of(prefs));
    void soon(_, _) => _schedule();
    _subs
      ..add(_ref.listen(profileProvider, soon))
      ..add(_ref.listen(notificationSettingsProvider, soon))
      ..add(_ref.listen(alarmsProvider.select((l) => l.length), soon))
      ..add(_ref.listen(locationAlarmsProvider.select((l) => l.length), soon))
      ..add(_ref.listen(remindersProvider.select((l) => l.length), soon))
      ..add(_ref.listen(tasksProvider.select((l) => l.length), soon))
      ..add(_ref.listen(notesProvider.select((l) => l.length), soon))
      ..add(_ref.listen(goalsProvider.select((s) => s.goals.length), soon));
    _life = AppLifecycleListener(onResume: () => syncNow(force: false));
    await syncNow(force: true);
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(CloudSync.debounce, () => syncNow(force: true));
  }

  /// [force]: write even if the last write was under 15 minutes ago.
  Future<void> syncNow({bool force = false}) async {
    if (!_ref.read(cloudSyncProvider).enabled || !_store.available) return;
    if (_running) return;
    final last = _lastWrite;
    if (!force && last != null && DateTime.now().difference(last) < _minGap) {
      return;
    }
    _running = true;
    try {
      final prefs = _ref.read(sharedPreferencesProvider);
      final data = await _build();
      data['photoUrl'] = await _syncAvatar();
      // Only write when something besides the activity time changed, or
      // the last write is old enough to refresh "last active".
      final fp = fingerprint(data);
      final same = prefs.getString(AppPrefKeys.cloudUserFingerprint) == fp;
      if (same && last != null && DateTime.now().difference(last) < _minGap) {
        return;
      }
      await _store.putUser({
        ...data,
        'lastActiveAt': DateTime.now().toUtc().toIso8601String(),
      });
      await prefs.setString(AppPrefKeys.cloudUserFingerprint, fp);
      _lastWrite = DateTime.now();
    } on Object catch (e, st) {
      AppLog.error('User profile not synced', e, st);
    } finally {
      _running = false;
    }
  }

  Future<Map<String, Object?>> _build() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    final p = _ref.read(profileProvider);
    final notif = _ref.read(notificationSettingsProvider);
    return {
      'supportId': SupportId.of(prefs),
      'name': p.userName.trim(),
      'avatarType': p.avatarKind.name,
      'avatarBuddy': p.avatarBuddy,
      'language': AppLocales.effective(p.localeCode),
      'theme': p.themeMode.name,
      'firstRunDone': p.firstRunDone,
      'notifications': {
        'enabled': notif.enabled,
        'reminders': notif.reminders,
        'goals': notif.goals,
      },
      'location': await _location(),
      'device': _device ??= await _deviceInfo(),
      'permissions': await _permissions(),
      'counts': {
        'alarms': _ref.read(alarmsProvider).length,
        'locationAlarms': _ref.read(locationAlarmsProvider).length,
        'reminders': _ref.read(remindersProvider).length,
        'tasks': _ref.read(tasksProvider).length,
        'notes': _ref.read(notesProvider).length,
        'goals': _ref.read(goalsProvider).goals.length,
      },
      'createdAt':
          prefs.getString(AppPrefKeys.cloudCreatedAt) ?? await _createdAt(),
    };
  }

  Future<String> _createdAt() async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _ref
        .read(sharedPreferencesProvider)
        .setString(AppPrefKeys.cloudCreatedAt, now);
    return now;
  }

  /// City-level only: coordinates rounded to ~1 km, and only with
  /// location permission. Null otherwise.
  Future<Map<String, Object?>?> _location() async {
    try {
      final source = _ref.read(locationSourceProvider);
      if (await source.access() == LocationAccess.denied) return null;
      final at = await source.lastKnown();
      if (at == null) return null;
      double round(double v) => (v * 100).roundToDouble() / 100;
      return {
        'city': _ref.read(weatherProvider).value?.city,
        'country': PlatformDispatcher.instance.locale.countryCode,
        'lat': round(at.latitude),
        'lng': round(at.longitude),
        'at': DateTime.now().toUtc().toIso8601String(),
      };
    } on Object {
      return null;
    }
  }

  Future<Map<String, Object?>> _deviceInfo() async {
    final out = <String, Object?>{
      'platform': Platform.operatingSystem,
      'deviceLanguage': PlatformDispatcher.instance.locale.toLanguageTag(),
    };
    try {
      final info = await PackageInfo.fromPlatform();
      out['appVersion'] = info.version;
      out['build'] = info.buildNumber;
    } on Object {
      // Leave out.
    }
    try {
      out['timezone'] = (await FlutterTimezone.getLocalTimezone()).identifier;
    } on Object {
      out['timezone'] = DateTime.now().timeZoneName;
    }
    try {
      final plugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await plugin.androidInfo;
        out['model'] = '${a.manufacturer} ${a.model}';
        out['osVersion'] =
            'Android ${a.version.release} (SDK ${a.version.sdkInt})';
      } else if (Platform.isIOS) {
        final i = await plugin.iosInfo;
        out['model'] = i.utsname.machine;
        out['osVersion'] = '${i.systemName} ${i.systemVersion}';
      }
    } on Object {
      // Leave out.
    }
    return out;
  }

  /// What usually explains "my alarm didn't ring" and similar.
  Future<Map<String, Object?>> _permissions() async {
    Future<String> status(Permission p) async {
      try {
        final s = await p.status;
        return s.isGranted || s.isLimited || s.isProvisional
            ? 'granted'
            : s.isPermanentlyDenied
            ? 'blocked'
            : 'denied';
      } on Object {
        return 'unknown';
      }
    }

    String? music;
    try {
      music = (await _ref.read(deviceMusicProvider).access(ask: false)).name;
    } on Object {
      music = null;
    }
    return {
      'notifications': await status(Permission.notification),
      if (Platform.isAndroid)
        'exactAlarms': await status(Permission.scheduleExactAlarm),
      if (Platform.isAndroid)
        'batteryOptimizationOff': await status(
          Permission.ignoreBatteryOptimizations,
        ),
      'location': (await _safeAccess()).name,
      'music': music,
    };
  }

  Future<LocationAccess> _safeAccess() async {
    try {
      return await _ref.read(locationSourceProvider).access();
    } on Object {
      return LocationAccess.denied;
    }
  }

  /// Uploads the profile picture when it changed; removes it when the user
  /// no longer has one. Returns the URL to store (or null).
  Future<String?> _syncAvatar() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    final p = _ref.read(profileProvider);
    final path = p.avatarPhotoPath;
    final url = prefs.getString(AppPrefKeys.cloudAvatarUrl);
    if (p.avatarKind != AvatarKind.photo || path == null) {
      if (url != null) {
        await _store.deleteAvatar();
        await prefs.remove(AppPrefKeys.cloudAvatarUrl);
        await prefs.remove(AppPrefKeys.cloudAvatarFingerprint);
      }
      return null;
    }
    final file = File(path);
    if (!file.existsSync()) return url;
    final stat = file.statSync();
    final fp = '${stat.size}-${stat.modified.millisecondsSinceEpoch}';
    if (url != null &&
        prefs.getString(AppPrefKeys.cloudAvatarFingerprint) == fp) {
      return url;
    }
    final fresh = await _store.uploadAvatar(file);
    await prefs.setString(AppPrefKeys.cloudAvatarUrl, fresh);
    await prefs.setString(AppPrefKeys.cloudAvatarFingerprint, fp);
    return fresh;
  }

  /// After the cloud copy was deleted: forget what was sent.
  Future<void> forget() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    for (final k in [
      AppPrefKeys.cloudUserFingerprint,
      AppPrefKeys.cloudAvatarUrl,
      AppPrefKeys.cloudAvatarFingerprint,
    ]) {
      await prefs.remove(k);
    }
    _lastWrite = null;
  }

  void _dispose() {
    _timer?.cancel();
    _life?.dispose();
    for (final s in _subs) {
      s.close();
    }
  }
}
