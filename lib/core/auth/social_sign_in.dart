// The Google and Apple SDKs behind one small interface (tests use a fake). Each returns null when the
// user closes the sign-in sheet.
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../env.dart';

class AppleCredential {
  const AppleCredential({required this.idToken, required this.rawNonce, this.givenName, this.familyName});
  final String idToken;

  /// Sent to the server, which checks that the token carries its SHA-256.
  final String rawNonce;

  /// Apple sends the name only the first time someone signs in to the app.
  final String? givenName, familyName;
}

/// A sign-in that could not start or finish (not a cancel). [reason] is for logs only.
class SocialSignInException implements Exception {
  const SocialSignInException(this.reason);
  final String reason;
  @override
  String toString() => 'SocialSignInException($reason)';
}

abstract interface class SocialSignIn {
  /// The Google ID token, or null when cancelled.
  Future<String?> google();

  /// The Apple ID token and nonce, or null when cancelled.
  Future<AppleCredential?> apple();
}

class PlatformSocialSignIn implements SocialSignIn {
  PlatformSocialSignIn({required this.env, required this.platform});

  final Env env;
  final TargetPlatform platform;
  Future<void>? _googleReady;

  @override
  Future<String?> google() async {
    if (env.google.webClientId.isEmpty) throw const SocialSignInException('GOOGLE_WEB_CLIENT_ID is not set');
    final g = GoogleSignIn.instance;
    _googleReady ??= g.initialize(
      clientId: platform == TargetPlatform.iOS && env.google.iosClientId.isNotEmpty ? env.google.iosClientId : null,
      serverClientId: env.google.webClientId,
    );
    await _googleReady;
    try {
      final account = await g.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const SocialSignInException('Google returned no ID token');
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw SocialSignInException('google ${e.code.name}');
    }
  }

  @override
  Future<AppleCredential?> apple() async {
    final rawNonce = randomNonce();
    // Android has no native Apple sign-in: Apple's web page, which returns through the API.
    final web = platform == TargetPlatform.android;
    if (web && env.appleServicesId.isEmpty) throw const SocialSignInException('APPLE_SERVICES_ID is not set');
    try {
      final c = await SignInWithApple.getAppleIDCredential(
        scopes: const [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
        nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
        webAuthenticationOptions: web
            ? WebAuthenticationOptions(clientId: env.appleServicesId, redirectUri: appleRedirectUri(env.apiBaseUrl))
            : null,
      );
      final idToken = c.identityToken;
      if (idToken == null) throw const SocialSignInException('Apple returned no ID token');
      return AppleCredential(idToken: idToken, rawNonce: rawNonce, givenName: c.givenName, familyName: c.familyName);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      throw SocialSignInException('apple ${e.code.name}');
    }
  }
}

/// The API's return URL for Apple's web flow (register the same URL for the Services ID at Apple).
Uri appleRedirectUri(String apiBaseUrl) {
  final base = apiBaseUrl.endsWith('/') ? apiBaseUrl.substring(0, apiBaseUrl.length - 1) : apiBaseUrl;
  return Uri.parse('$base/auth/apple/callback');
}

/// 32 random URL-safe characters.
String randomNonce([Random? random]) {
  const chars = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';
  final r = random ?? Random.secure();
  return List.generate(32, (_) => chars[r.nextInt(chars.length)]).join();
}
