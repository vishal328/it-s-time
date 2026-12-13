import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:alarm/alarm.dart' show AlarmSettings, NotificationSettings;
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/alarms/alarm_engine.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/services/notification_service.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/permission_service.dart';
import 'package:its_time/utils/app_colors.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';

/// What the app may do with location.
enum LocationAccess { denied, whenInUse, always }

/// The phone's location, behind an interface so tests use a fake.
abstract class LocationSource {
  Future<LocationAccess> access();

  /// Asks for "while using the app".
  Future<LocationAccess> requestWhenInUse();

  /// Asks for "Always" (iOS) / "Allow all the time" (Android), after
  /// [requestWhenInUse] was granted.
  Future<LocationAccess> requestAlways();

  Future<LatLng?> lastKnown();

  /// Android 13+: the notification permission location alarms ring with.
  Future<void> requestNotifications();

  Future<LatLng?> current();

  /// Position updates. Keeps running in the background: an Android
  /// foreground service with [notificationTitle] / [notificationText],
  /// iOS background location.
  Stream<GeoFix> watch({
    required int distanceFilter,
    required bool high,
    required String notificationTitle,
    required String notificationText,
  });
}

class DeviceLocationSource implements LocationSource {
  const DeviceLocationSource();

  static Future<LocationAccess> _read() async {
    if (await Permission.locationAlways.isGranted) return LocationAccess.always;
    if (await Permission.locationWhenInUse.isGranted) {
      return LocationAccess.whenInUse;
    }
    return LocationAccess.denied;
  }

  @override
  Future<LocationAccess> access() => _read();

  @override
  Future<LocationAccess> requestWhenInUse() async {
    await Permission.locationWhenInUse.request();
    return _read();
  }

  @override
  Future<LocationAccess> requestAlways() async {
    await Permission.locationAlways.request();
    return _read();
  }

  @override
  Future<void> requestNotifications() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await PermissionService.requestIfAskable(Permission.notification);
  }

  @override
  Future<LatLng?> lastKnown() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      return p == null ? null : LatLng(p.latitude, p.longitude);
    } on Object {
      return null;
    }
  }

  @override
  Future<LatLng?> current() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(p.latitude, p.longitude);
    } on Object {
      return null;
    }
  }

  @override
  Stream<GeoFix> watch({
    required int distanceFilter,
    required bool high,
    required String notificationTitle,
    required String notificationText,
  }) {
    final accuracy = high ? LocationAccuracy.high : LocationAccuracy.medium;
    final LocationSettings settings;
    if (!kIsWeb && Platform.isAndroid) {
      settings = AndroidSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: notificationTitle,
          notificationText: notificationText,
          notificationIcon: const AndroidResource(
            name: 'ic_launcher',
            defType: 'mipmap',
          ),
          enableWakeLock: false,
          setOngoing: true,
          color: const Color(0xFF2563EB),
        ),
      );
    } else if (!kIsWeb && Platform.isIOS) {
      settings = AppleSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        activityType: ActivityType.otherNavigation,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    } else {
      settings = LocationSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
      );
    }
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (p) =>
          GeoFix(LatLng(p.latitude, p.longitude), p.timestamp, speed: p.speed),
    );
  }
}

final locationSourceProvider = Provider<LocationSource>(
  (ref) => const DeviceLocationSource(),
);

/// Rings a location alarm: the full-screen alarm with its sound.
abstract class LocationRinger {
  Future<void> ring(LocationAlarm alarm, String title, String body);

  Future<void> stop(LocationAlarm alarm);
}

class NoopLocationRinger implements LocationRinger {
  const NoopLocationRinger();

  @override
  Future<void> ring(LocationAlarm alarm, String title, String body) async {}

  @override
  Future<void> stop(LocationAlarm alarm) async {}
}

final locationRingerProvider = Provider<LocationRinger>(
  (ref) => const NoopLocationRinger(),
);

/// Rings through the `alarm` plugin, like a clock alarm: over the lock
/// screen, with the place's sound and vibration. `main` shows the arrival
/// screen while it rings.
class AlarmLocationRinger implements LocationRinger {
  AlarmLocationRinger(this._engine, this._texts);

  final AlarmEngine _engine;
  final NotificationTexts Function() _texts;

  static AlarmSettings settingsFor(
    LocationAlarm alarm,
    String title,
    String body,
    DateTime at,
    NotificationTexts texts,
  ) {
    final item = AlarmItem(
      id: alarm.id,
      notificationId: alarm.notificationId,
      hour: at.hour,
      minute: at.minute,
      vibrate: alarm.vibrate,
      createdAt: alarm.createdAt,
    ).withSound(alarm.soundOrDefault);
    return buildAlarmSettings(item, at, texts).copyWith(
      notificationSettings: NotificationSettings(
        title: title,
        body: body,
        stopButton: texts.stop,
        icon: 'ic_notification',
        iconColor: AppColors.primary,
      ),
      payload: () => '${NotificationService.locationPayloadPrefix}${alarm.id}',
    );
  }

  @override
  Future<void> ring(LocationAlarm alarm, String title, String body) {
    final at = AppUtils.now().add(const Duration(seconds: 1));
    return _engine.set(settingsFor(alarm, title, body, at, _texts()));
  }

  @override
  Future<void> stop(LocationAlarm alarm) => _engine.stop(alarm.notificationId);
}
