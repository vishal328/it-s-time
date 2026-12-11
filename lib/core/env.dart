// App settings. One build for everyone: debug builds (flutter run) add the developer tools,
// release builds (flutter build ... --release) leave them out.
import 'package:flutter/foundation.dart';

/// The website: share pages (/u/{username}) and the legal pages. Also the app-link host in
/// AndroidManifest.xml and Runner.entitlements: change them together.
const kSiteUrl = 'https://vibra.zgram.org';

/// The reserved ngrok domain of the local API (NGROK_DOMAIN in Vibra_Backend/.env).
const _localApi = 'https://cheddar-reunite-bakery.ngrok-free.dev';
const _localWs = 'wss://cheddar-reunite-bakery.ngrok-free.dev';

class Env {
  const Env({
    required this.isDev,
    required this.apiBaseUrl,
    required this.wsUrl,
    required this.sentryDsn,
    this.firebase,
    this.google = const GoogleEnv(),
  });

  /// Release builds use the production API (Vibra_Backend on api-vibra.zgram.org); debug builds
  /// (flutter run) use the local API through its ngrok URL (pnpm dev + pnpm dev:tunnel in
  /// Vibra_Backend).
  static const app = Env(
    isDev: kDevBuild,
    apiBaseUrl: kDevBuild ? '$_localApi/api/v1' : 'https://api-vibra.zgram.org/api/v1',
    wsUrl: kDevBuild ? _localWs : 'wss://api-vibra.zgram.org',
    sentryDsn: '',
    firebase: FirebaseEnv(
      projectId: 'vibra-412b3',
      senderId: '562132849570',
      storageBucket: 'vibra-412b3.firebasestorage.app',
      androidAppId: '1:562132849570:android:23b49f08460384cf5798fb',
      androidApiKey: 'AIzaSyCChh7yPmqhjb-vxvqwll4w_Iv8F-l0l_Y',
      iosAppId: '1:562132849570:ios:e1df3c17168b026f5798fb',
      iosApiKey: 'AIzaSyCWy8tS3bC1DAnxCk0ah_ltc6xa102ARj8',
      iosBundleId: 'com.vibra.social',
    ),
    google: GoogleEnv(
      webClientId: '562132849570-7a7j5b35331eso81ocb7p9o4qd7fk3ul.apps.googleusercontent.com',
      // Its reversed form is also the Google URL scheme in ios/Runner/Info.plist: change both together.
      iosClientId: '562132849570-m1m9k5p1l6tdcomfojctjq2i8coesamb.apps.googleusercontent.com',
    ),
  );

  /// Debug build: developer screens, email login, local ws:// allowed.
  final bool isDev;

  /// Base of every API call, ending in /api/v1.
  final String apiBaseUrl;

  /// Socket.IO server (D-01).
  final String wsUrl;

  /// Empty: Sentry is off.
  final String sentryDsn;

  /// Null: push is off.
  final FirebaseEnv? firebase;

  /// Google Sign-In client IDs (from the Firebase app files: google-services.json / GoogleService-Info.plist).
  /// The account picker uses them; Firebase Authentication then signs in. Not secrets.
  final GoogleEnv google;
}

/// True only in a debug build. A compile-time constant, so code behind `if (kDevBuild)` (the email
/// login) is left out of release builds entirely.
const bool kDevBuild = kDebugMode;

class GoogleEnv {
  const GoogleEnv({this.webClientId = '', this.iosClientId = ''});

  /// The Web client ID: Google puts it in the ID token's audience, which the server checks.
  final String webClientId;

  /// The iOS client ID (iOS only). Its reversed form is the app's URL scheme (ios/Runner/Info.plist).
  final String iosClientId;
}

/// The Firebase app (Firebase console > Project settings > Your apps). Not secrets.
class FirebaseEnv {
  const FirebaseEnv({
    required this.projectId,
    required this.senderId,
    required this.storageBucket,
    required this.androidAppId,
    required this.androidApiKey,
    required this.iosAppId,
    required this.iosApiKey,
    required this.iosBundleId,
  });

  final String projectId, senderId, storageBucket, androidAppId, androidApiKey, iosAppId, iosApiKey, iosBundleId;
}
