import 'dart:io';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The phone's key in the cloud: `users/{deviceId}`. No accounts.
///
/// Android: a hash of the app-scoped Android ID, which stays the same
/// after a reinstall, so the backup comes back. iOS: a hash of the vendor
/// ID. Elsewhere, or when those aren't available: random. Always 32 hex
/// characters, unguessable, and never the raw hardware ID.
abstract final class DeviceId {
  static const _salt = 'its_time.cloud.v1';
  static const _channel = MethodChannel('its_time/device_id');

  static Future<String> of(SharedPreferences prefs) async {
    final saved = prefs.getString(AppPrefKeys.cloudDeviceId);
    if (saved != null && saved.length >= 32) return saved;
    final id = await _derive() ?? random(Random.secure());
    await prefs.setString(AppPrefKeys.cloudDeviceId, id);
    return id;
  }

  static Future<String?> _derive() async {
    try {
      String? raw;
      if (Platform.isAndroid) {
        raw = await _channel.invokeMethod<String>('androidId');
        // A few old emulators report this fixed value.
        if (raw == '9774d56d682e549c') raw = null;
      } else if (Platform.isIOS) {
        raw = (await DeviceInfoPlugin().iosInfo).identifierForVendor;
      }
      if (raw == null || raw.isEmpty) return null;
      return hash(raw);
    } on Object {
      return null;
    }
  }

  static String hash(String raw) =>
      sha256.convert(utf8.encode('$_salt:$raw')).toString().substring(0, 32);

  static String random(Random r) => [
    for (var i = 0; i < 16; i++)
      r.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}
