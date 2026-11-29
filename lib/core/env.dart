// Build-time settings from --dart-define-from-file=env/<flavor>.json.
enum Flavor { dev, staging, prod }

class Env {
  const Env({
    required this.flavor,
    required this.apiBaseUrl,
    required this.wsUrl,
    required this.sentryDsn,
    this.devUserToken = '',
    this.firebase,
  });

  factory Env.fromEnvironment() {
    const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
    return Env(
      flavor: Flavor.values.firstWhere((f) => f.name == flavor, orElse: () => Flavor.dev),
      apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
      wsUrl: const String.fromEnvironment('WS_URL'),
      sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
      // Ignored outside the dev flavor (see devUserToken).
      devUserToken: flavor == 'dev' ? const String.fromEnvironment('DEV_USER_TOKEN') : '',
      firebase: FirebaseEnv.fromEnvironment(),
    );
  }

  final Flavor flavor;

  /// Base of every API call, ending in /api/v1 (the ngrok domain in dev).
  final String apiBaseUrl;

  /// Socket.IO server (D-01).
  final String wsUrl;

  /// Empty: Sentry is off.
  final String sentryDsn;

  /// Dev flavor only: an app-user token from `pnpm dev:user-token` (vibra-server) until sign-in exists.
  final String devUserToken;

  /// Null when the env file has no Firebase app: push is off (CI, developers without Firebase).
  final FirebaseEnv? firebase;

  bool get isDev => flavor == Flavor.dev;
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
