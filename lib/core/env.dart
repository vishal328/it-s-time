// Build-time settings from --dart-define-from-file=env/<flavor>.json.
enum Flavor { dev, staging, prod }

class Env {
  const Env({
    required this.flavor,
    required this.apiBaseUrl,
    required this.wsUrl,
    required this.sentryDsn,
    this.firebase,
    this.google = const GoogleEnv(),
    this.appleServicesId = '',
  });

  factory Env.fromEnvironment() {
    const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
    return Env(
      flavor: Flavor.values.firstWhere((f) => f.name == flavor, orElse: () => Flavor.dev),
      apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
      wsUrl: const String.fromEnvironment('WS_URL'),
      sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
      firebase: FirebaseEnv.fromEnvironment(),
      google: const GoogleEnv(
        webClientId: String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
        iosClientId: String.fromEnvironment('GOOGLE_IOS_CLIENT_ID'),
      ),
      appleServicesId: const String.fromEnvironment('APPLE_SERVICES_ID'),
    );
  }

  final Flavor flavor;

  /// Base of every API call, ending in /api/v1 (the ngrok domain in dev).
  final String apiBaseUrl;

  /// Socket.IO server (D-01).
  final String wsUrl;

  /// Empty: Sentry is off.
  final String sentryDsn;

  /// Null when the env file has no Firebase app: push is off (CI, developers without Firebase).
  final FirebaseEnv? firebase;

  /// Google Sign-In client IDs (Google Cloud console > Credentials). Not secrets.
  final GoogleEnv google;

  /// Sign in with Apple on Android: the Services ID whose return URL is `<API>/auth/apple/callback`.
  final String appleServicesId;

  bool get isDev => flavor == Flavor.dev;
}

/// True only in a dev-flavor build. A compile-time constant, so code behind `if (kDevBuild)` (the email
/// login) is left out of staging and production builds entirely.
const bool kDevBuild = String.fromEnvironment('FLAVOR', defaultValue: 'dev') == 'dev';

class GoogleEnv {
  const GoogleEnv({this.webClientId = '', this.iosClientId = ''});

  /// The Web client ID: Google puts it in the ID token's audience, which the server checks.
  final String webClientId;

  /// The iOS client ID (iOS only). Its reversed form is the app's URL scheme (added at build time).
  final String iosClientId;
}

/// The Firebase app of this flavor (Firebase console > Project settings > Your apps). Not secrets.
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

  static FirebaseEnv? fromEnvironment() {
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    if (projectId.isEmpty) return null;
    return const FirebaseEnv(
      projectId: projectId,
      senderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
      storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
      androidAppId: String.fromEnvironment('FIREBASE_ANDROID_APP_ID'),
      androidApiKey: String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
      iosAppId: String.fromEnvironment('FIREBASE_IOS_APP_ID'),
      iosApiKey: String.fromEnvironment('FIREBASE_IOS_API_KEY'),
      iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
    );
  }

  final String projectId, senderId, storageBucket, androidAppId, androidApiKey, iosAppId, iosApiKey, iosBundleId;
}
