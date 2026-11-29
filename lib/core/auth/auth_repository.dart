// Sign-in, refresh and sign-out against the API (A-01). Tokens and the user summary are saved in
// secure storage; nothing else on the phone holds them.
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../api/generated/vibra_api.dart';
import '../storage/secure_store.dart';

/// Requests that must not carry (or refresh) the access token.
final _skipAuth = Options(extra: {kSkipAuth: true});

/// The API client's refresher: new tokens (the user summary is saved too), or null when the server
/// ended the session (401/403). Network errors are rethrown, so the session is kept for later.
Future<AuthTokens?> refreshSessionTokens(VibraApi api, SecureStore store, String refreshToken) async {
  try {
    final s = (await api.auth.refreshSession(
      options: _skipAuth,
      body: RefreshTokenBody(refreshToken: refreshToken),
    )).data!;
    await store.writeUser(StoredUser(id: s.user.id, onboardingStep: s.user.onboardingStep, displayName: s.user.displayName));
    return AuthTokens(accessToken: s.accessToken, refreshToken: s.refreshToken);
  } on DioException catch (e) {
    final status = e.response?.statusCode;
    if (status == 401 || status == 403) return null;
    rethrow;
  }
}

class AuthRepository {
  AuthRepository({required this.api, required this.store, required this.appVersion, TargetPlatform? platform})
    : _platform = platform ?? defaultTargetPlatform;

  final VibraApi api;
  final SecureStore store;
  final Future<String> Function() appVersion;
  final TargetPlatform _platform;

  Future<StoredUser> signInWithGoogle(String idToken) => _run(
    () async => (await api.auth.signInWithGoogle(
      options: _skipAuth,
      body: GoogleSignInBody(idToken: idToken, device: await _device()),
    )).data!,
  );

  Future<StoredUser> signInWithApple({
    required String idToken,
    required String rawNonce,
    String? givenName,
    String? familyName,
  }) => _run(
    () async => (await api.auth.signInWithApple(
      options: _skipAuth,
      body: AppleSignInBody(
        idToken: idToken,
        nonce: rawNonce,
        name: givenName == null && familyName == null
            ? null
            : AppleSignInBodyName(givenName: givenName, familyName: familyName),
        device: await _device(),
      ),
    )).data!,
  );

  /// Dev flavor only (the server has no such route in production).
  Future<StoredUser> devLogin(String email) => _run(
    () async => (await api.auth.devLogin(
      options: _skipAuth,
      body: DevLoginBody(email: email, device: await _device()),
    )).data!,
  );

  /// Renews the session: new tokens and the current user. Throws [ApiException] (401/403 = signed out).
  Future<StoredUser> refresh() async {
    final tokens = await store.readTokens();
    if (tokens == null) throw const ApiException(status: 401, code: 'NO_SESSION', message: '');
    return _run(
      () async => (await api.auth.refreshSession(
        options: _skipAuth,
        body: RefreshTokenBody(refreshToken: tokens.refreshToken),
      )).data!,
    );
  }

  /// For the Dio interceptor: see [refreshSessionTokens].
  Future<AuthTokens?> refreshTokens(String refreshToken) => refreshSessionTokens(api, store, refreshToken);

  /// Ends the session on the server (which also stops pushes to this phone) and on this phone. The
  /// server call is best effort: offline, the phone is signed out anyway.
  Future<void> signOut() async {
    final tokens = await store.readTokens();
    if (tokens != null) {
      try {
        await api.auth.logout(options: _skipAuth, body: RefreshTokenBody(refreshToken: tokens.refreshToken));
      } on DioException catch (_) {}
    }
    await store.clearTokens();
  }

  Future<StoredUser> _run(Future<AuthSession> Function() call) async {
    final AuthSession s;
    try {
      s = await call();
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    await store.writeTokens(AuthTokens(accessToken: s.accessToken, refreshToken: s.refreshToken));
    final user = _user(s);
    await store.writeUser(user);
    return user;
  }

  StoredUser _user(AuthSession s) =>
      StoredUser(id: s.user.id, onboardingStep: s.user.onboardingStep, displayName: s.user.displayName);

  Future<SignInDevice> _device() async => SignInDevice(
    deviceId: await store.deviceId(),
    platform: _platform == TargetPlatform.iOS ? SignInDevicePlatform.ios : SignInDevicePlatform.android,
    appVersion: await appVersion(),
    osVersion: _osVersion(),
    locale: _clip(PlatformDispatcher.instance.locale.toLanguageTag(), 16),
    timezone: _clip(DateTime.now().timeZoneName, 64),
  );

  static String? _clip(String v, int max) => v.isEmpty ? null : (v.length > max ? v.substring(0, max) : v);

  static String? _osVersion() {
    try {
      return _clip(Platform.operatingSystemVersion, 32);
    } catch (_) {
      return null;
    }
  }
}
