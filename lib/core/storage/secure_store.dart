// Tokens and the device ID live only in the platform's secure storage (Keychain / Android Keystore).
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

class SecureStore {
  SecureStore(this._kv, {Random? random}) : _random = random ?? Random.secure();

  final SecureKeyValue _kv;
  final Random _random;

  static const _access = 'auth.access_token';
  static const _refresh = 'auth.refresh_token';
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

  Future<void> clearTokens() async {
    await _kv.delete(_access);
    await _kv.delete(_refresh);
  }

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
