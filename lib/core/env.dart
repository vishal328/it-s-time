// Build-time settings from --dart-define-from-file=env/<flavor>.json.
enum Flavor { dev, staging, prod }

class Env {
  const Env({
    required this.flavor,
    required this.apiBaseUrl,
    required this.wsUrl,
    required this.sentryDsn,
    this.devUserToken = '',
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

  bool get isDev => flavor == Flavor.dev;
}
