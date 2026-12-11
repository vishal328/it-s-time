// Google and Apple sign-in through Firebase Authentication, behind one small interface (tests use a
// fake). Each returns the Firebase ID token the server checks, or null when the user closes the sheet.
//   Google: the native Google account picker (google_sign_in), then Firebase signs in with it.
//   Apple:  Firebase's Apple provider (native on iOS, Apple's web page on Android).
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../env.dart';
import '../firebase/firebase_app.dart';

class AppleCredential {
  const AppleCredential({required this.idToken, this.rawNonce, this.givenName, this.familyName});

  /// The Firebase ID token.
  final String idToken;

  /// Not used with Firebase sign-in (Firebase checks Apple's nonce itself).
  final String? rawNonce;

  /// Apple shares the name only the first time someone signs in to the app.
  final String? givenName, familyName;
}

/// Whether a Google sign-in error is the person closing the account sheet. Android's Credential Manager
/// reports some failures as a cancellation too: a picked account that Google then refuses ("[16] Account
/// reauth failed", e.g. when the app's signing key isn't registered for its OAuth client) must show an
/// error, not look like nothing happened.
bool isGoogleUserCancel(GoogleSignInException e) {
  if (e.code == GoogleSignInExceptionCode.interrupted) return true;
  if (e.code != GoogleSignInExceptionCode.canceled) return false;
  final d = (e.description ?? '').toLowerCase();
  return d.isEmpty || (d.contains('cancel') && !d.contains('reauth'));
}

/// A sign-in that could not start or finish (not a cancel). [reason] is for logs only.
class SocialSignInException implements Exception {
  const SocialSignInException(this.reason);
  final String reason;
  @override
  String toString() => 'SocialSignInException($reason)';
}

abstract interface class SocialSignIn {
  /// The Firebase ID token after a Google sign-in, or null when cancelled.
  Future<String?> google();

  /// The Firebase ID token (and the first-time name) after an Apple sign-in, or null when cancelled.
  Future<AppleCredential?> apple();

  /// Signs out of Firebase and Google on this phone (the app's own session ends separately).
  Future<void> signOut();
}

/// Firebase error codes that mean the person closed the sign-in sheet.
const _cancelCodes = {'canceled', 'cancelled', 'web-context-canceled', 'web-context-cancelled', 'user-cancelled'};

class PlatformSocialSignIn implements SocialSignIn {
  PlatformSocialSignIn({required this.env, required this.platform});

  final Env env;
  final TargetPlatform platform;
  Future<void>? _googleReady;

  Future<FirebaseAuth> _auth() async {
    final firebase = env.firebase;
    if (firebase == null) throw const SocialSignInException('Firebase is not set up (Env.firebase)');
    await ensureFirebase(firebase);
    return FirebaseAuth.instance;
  }

  Future<String> _idToken(UserCredential c) async {
    final token = await c.user?.getIdToken();
    if (token == null) throw const SocialSignInException('Firebase returned no ID token');
    return token;
  }

  @override
  Future<String?> google() async {
    if (env.google.webClientId.isEmpty) throw const SocialSignInException('Google web client ID is not set');
    final auth = await _auth();
    final g = GoogleSignIn.instance;
    _googleReady ??= g.initialize(
      clientId: platform == TargetPlatform.iOS && env.google.iosClientId.isNotEmpty ? env.google.iosClientId : null,
      serverClientId: env.google.webClientId,
    );
    await _googleReady;
    final String googleIdToken;
    try {
      final account = await g.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw const SocialSignInException('Google returned no ID token');
      googleIdToken = token;
    } on GoogleSignInException catch (e) {
      if (isGoogleUserCancel(e)) return null;
      throw SocialSignInException('google ${e.code.name}: ${e.description}');
    }
    try {
      return await _idToken(await auth.signInWithCredential(GoogleAuthProvider.credential(idToken: googleIdToken)));
    } on FirebaseAuthException catch (e) {
      throw SocialSignInException('firebase google ${e.code}');
    }
  }

  @override
  Future<AppleCredential?> apple() async {
    final auth = await _auth();
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    try {
      final c = await auth.signInWithProvider(provider);
      final name = c.user?.displayName?.trim();
      final parts = name == null || name.isEmpty ? const <String>[] : name.split(RegExp(r'\s+'));
      return AppleCredential(
        idToken: await _idToken(c),
        givenName: parts.isEmpty ? null : parts.first,
        familyName: parts.length < 2 ? null : parts.sublist(1).join(' '),
      );
    } on FirebaseAuthException catch (e) {
      if (_cancelCodes.contains(e.code)) return null;
      throw SocialSignInException('firebase apple ${e.code}');
    }
  }

  @override
  Future<void> signOut() async {
    if (env.firebase == null) return;
    try {
      await (await _auth()).signOut();
      if (_googleReady != null) await GoogleSignIn.instance.signOut();
    } on Object catch (_) {
      // Best effort: the app's own session is what counts.
    }
  }
}
