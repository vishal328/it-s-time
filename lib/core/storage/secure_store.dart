// Tokens, the signed-in user's summary and the device ID live only in the platform's secure storage (Keychain / Android Keystore).
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The storage calls this wrapper needs; in-memory in tests.
abstract interface class SecureKeyValue {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class PlatformSecureKeyValue implements SecureKeyValue {
  PlatformSecureKeyValue([FlutterSecureStorage? storage]) : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;

  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String value) => _s.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

class MemorySecureKeyValue implements SecureKeyValue {
  final Map<String, String> values = {};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});
  final String accessToken;
  final String refreshToken;
}

class StoredUser {
  const StoredUser({required this.id, required this.onboardingStep, this.displayName});
  factory StoredUser.fromJson(Map<String, Object?> j) => StoredUser(
    id: j['id']! as String,
    onboardingStep: j['onboardingStep']! as String,
    displayName: j['displayName'] as String?,
  );
  final String id;

  /// details, avatar, tags, vibe or done (the server's onboarding steps).
  final String onboardingStep;
  final String? displayName;

  bool get onboarded => onboardingStep == 'done';
  Map<String, Object?> toJson() => {'id': id, 'onboardingStep': onboardingStep, 'displayName': displayName};

  @override
  bool operator ==(Object other) =>
      other is StoredUser && other.id == id && other.onboardingStep == onboardingStep && other.displayName == displayName;
  @override
  int get hashCode => Object.hash(id, onboardingStep, displayName);
}

class SecureStore {
  SecureStore(this._kv, {Random? random}) : _random = random ?? Random.secure();

  final SecureKeyValue _kv;
  final Random _random;

  static const _access = 'auth.access_token';
  static const _refresh = 'auth.refresh_token';
  static const _user = 'auth.user';
  static const _deviceId = 'device.id';

  Future<AuthTokens?> readTokens() async {
    final access = await _kv.read(_access);
    final refresh = await _kv.read(_refresh);
    return access == null || refresh == null ? null : AuthTokens(accessToken: access, refreshToken: refresh);
  }

  Future<void> writeTokens(AuthTokens tokens) async {
    await _kv.write(_access, tokens.accessToken);
    await _kv.write(_refresh, tokens.refreshToken);
  }

  /// Signs out on this phone: tokens and the user summary. The device ID stays.
  Future<void> clearTokens() async {
    await _kv.delete(_access);
    await _kv.delete(_refresh);
    await _kv.delete(_user);
  }

  /// The last user summary the API sent (picks the first screen when the app opens offline).
  Future<StoredUser?> readUser() async {
    final raw = await _kv.read(_user);
    if (raw == null) return null;
    try {
      return StoredUser.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeUser(StoredUser user) => _kv.write(_user, jsonEncode(user.toJson()));

  /// A random ID for this install (UUID v4 format), created once and kept in secure storage.
  Future<String> deviceId() async {
    final existing = await _kv.read(_deviceId);
    if (existing != null) return existing;
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    final id = '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
    await _kv.write(_deviceId, id);
    return id;
  }
}
