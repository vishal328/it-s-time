// Who is signed in. On launch the app renews the session with the API (which also says how far
// onboarding got); offline it uses the saved summary. Sign-in, sign-out and an ended session (the API
// refused the refresh token) all change it, and the router follows.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../providers.dart';
import '../storage/secure_store.dart';
import 'auth_repository.dart';
import 'social_sign_in.dart';

enum SessionStatus { unknown, signedOut, signedIn }

class Session {
  const Session._(this.status, this.user);
  const Session.signedIn(StoredUser user) : this._(SessionStatus.signedIn, user);
  static const unknown = Session._(SessionStatus.unknown, null);
  static const signedOut = Session._(SessionStatus.signedOut, null);

  final SessionStatus status;
  final StoredUser? user;

  @override
  bool operator ==(Object other) => other is Session && other.status == status && other.user == user;
  @override
  int get hashCode => Object.hash(status, user);
}

final socialSignInProvider = Provider<SocialSignIn>(
  (ref) => PlatformSocialSignIn(env: ref.watch(envProvider), platform: ref.watch(platformProvider)),
);

final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    api: ref.watch(apiProvider),
    store: ref.watch(secureStoreProvider),
    appVersion: () => ref.read(appVersionProvider.future),
    platform: ref.watch(platformProvider),
  ),
);

final sessionProvider = NotifierProvider<SessionController, Session>(SessionController.new);

class SessionController extends Notifier<Session> {
  @override
  Session build() {
    // The API client tells us when the server ends the session (a refused refresh token).
    authInterceptorOf(ref.read(dioProvider)).onSignedOut = ended;
    unawaited(Future.microtask(restore));
    return Session.unknown;
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);
  SecureStore get _store => ref.read(secureStoreProvider);

  /// Launch: renew the session (the same single refresh the API client uses), then pick the screen.
  Future<void> restore() async {
    if (await _store.readTokens() == null) {
      state = Session.signedOut;
      return;
    }
    try {
      final tokens = await authInterceptorOf(ref.read(dioProvider)).refreshNow();
      if (tokens == null) {
        state = Session.signedOut;
        return;
      }
    } catch (_) {
      // Offline or the API is down: keep the session and use the saved summary.
    }
    final user = await _store.readUser();
    if (user == null) {
      await _store.clearTokens();
      state = Session.signedOut;
    } else {
      state = Session.signedIn(user);
    }
  }

  /// Google sign-in through Firebase. False when the user closed the Google sheet. Throws [ApiException] or
  /// [SocialSignInException].
  Future<bool> signInWithGoogle() async {
    final idToken = await ref.read(socialSignInProvider).google();
    if (idToken == null) return false;
    _signedIn(await _repo.signInWithGoogle(idToken));
    return true;
  }

  Future<bool> signInWithApple() async {
    final c = await ref.read(socialSignInProvider).apple();
    if (c == null) return false;
    _signedIn(await _repo.signInWithApple(idToken: c.idToken, rawNonce: c.rawNonce, givenName: c.givenName, familyName: c.familyName));
    return true;
  }

  /// Debug builds only.
  Future<void> devLogin(String email) async => _signedIn(await _repo.devLogin(email));

  Future<void> signOut() async {
    await _repo.signOut();
    await ref.read(socialSignInProvider).signOut();
    state = Session.signedOut;
  }

  /// Onboarding moved on (A-04): the saved summary and the router follow.
  Future<void> setOnboardingStep(String step) async {
    final user = state.user;
    if (user == null || user.onboardingStep == step) return;
    final next = StoredUser(id: user.id, onboardingStep: step, displayName: user.displayName);
    await _store.writeUser(next);
    state = Session.signedIn(next);
  }

  /// The API refused the refresh token (signed out elsewhere, reuse, ban): back to Welcome.
  void ended() {
    if (state.status != SessionStatus.signedOut) state = Session.signedOut;
  }

  /// Push registers this device once signed in (push_providers.dart listens to the session).
  void _signedIn(StoredUser user) => state = Session.signedIn(user);
}
