import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/analytics/analytics.dart';
import 'package:vibra_app/app.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/auth/social_sign_in.dart';
import 'package:vibra_app/core/db/app_database.dart';
import 'package:vibra_app/core/env.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/push/push_backend.dart';
import 'package:vibra_app/core/push/push_providers.dart';
import 'package:vibra_app/core/realtime/realtime_manager.dart';
import 'package:vibra_app/features/location/data/location_source.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:vibra_app/features/auth/presentation/welcome_screen.dart';

import 'fake_realtime.dart';

const devEnv = Env(
  isDev: true,
  apiBaseUrl: 'https://vibra-dev.ngrok-free.app/api/v1',
  wsUrl: 'wss://vibra-dev.ngrok-free.app',
  sentryDsn: '',
);
const prodEnv = Env(isDev: false, apiBaseUrl: 'https://api.vibra.app/api/v1', wsUrl: 'wss://api.vibra.app', sentryDsn: '');

class FakeResponse {
  const FakeResponse(this.status, [this.body, this.headers = const {}]);
  final int status;
  final Object? body;
  final Map<String, String> headers;
}

/// A fake server: routes requests to a handler and records them.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);
  FakeResponse Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];
  bool offline = false;

  /// Holds a reply until the returned future completes (null: answer at once), e.g. a slow server.
  Future<void>? Function(RequestOptions options)? hold;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    if (offline) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    final wait = hold?.call(options);
    if (wait != null) await wait;
    final r = handler(options);
    return ResponseBody.fromString(
      r.body == null ? '' : jsonEncode(r.body),
      r.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final e in r.headers.entries) e.key: [e.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> publicConfig({
  int version = 1,
  bool maintenance = false,
  String message = '',
  String minIos = '1.0.0',
  String minAndroid = '1.0.0',
  Map<String, bool> features = const {'discover': true, 'explore': true},
  Map<String, bool> login = const {'google': true, 'apple': true, 'email': false},
  List<String> discoverGenders = const ['man', 'woman', 'trans-woman', 'trans-man', 'non-binary'],
  bool ads = false,
  int nativeEvery = 8,
  List<String> adsOff = const [],
  Map<String, int> nativeEveryBy = const {},
}) => {
  'version': version,
  'features': features,
  'login': login,
  'minAppVersion': {'ios': minIos, 'android': minAndroid},
  'maintenance': {'enabled': maintenance, 'message': message},
  'uploads': {
    'imageMaxBytes': 307200,
    'imageMaxDimension': 1600,
    'imageFormats': ['webp'],
    'voiceMaxSeconds': 60,
  },
  'onboarding': {
    'minAge': 18,
    'minTags': 0,
    'vibeHours': 24,
    'welcomeText': {'en': 'Welcome to Vibra, {name}! 🎉'},
    'vibes': [
      {'key': 'wanna-chat', 'emoji': '💬', 'label': 'Wanna Chat', 'labelI18n': <String, String>{}},
      {'key': 'deep-talks', 'emoji': '🌙', 'label': 'Deep Talks', 'labelI18n': <String, String>{}},
    ],
  },
  'legal': {
    'termsUrl': 'https://vibra.test/terms',
    'privacyUrl': 'https://vibra.test/privacy',
    'guidelinesUrl': 'https://vibra.test/guidelines',
    'supportUrl': 'https://vibra.test/support',
    'deleteAccountUrl': 'https://vibra.test/delete-account',
  },
  'chat': {
    'reactions': ['❤️', '😂', '😮', '😢', '🙏', '👍'],
    'unsendHours': 48,
  },
  'posts': {'maxImages': 4, 'maxLength': 1000, 'maxHashtags': 10},
  // Ads off by default in tests (ads_test.dart turns them on).
  'ads': {
    'enabled': ads,
    'units': <String, Object?>{},
    'nativeEvery': nativeEvery,
    'interstitialCooldownSeconds': 180,
    'appOpenCooldownSeconds': 300,
    'rewardedMatchesPerDay': 3,
    'nativeEveryBy': nativeEveryBy,
    'disabled': adsOff,
    'visitorsFree': 3,
    'visitorsPerAd': 3,
    'visitorUnlocksPerDay': 10,
  },
  'analytics': {
    'clientEvents': ['app.open', 'screen.view', 'push.opened', 'banner.seen', 'banner.tapped'],
  },
  'discover': {
    'genderOptions': discoverGenders,
    'orientationOptions': ['straight', 'gay', 'lesbian', 'bisexual', 'pansexual', 'asexual', 'queer'],
    'ageMin': 18,
    'ageMax': 99,
    'vipOnlyFilters': <Object?>[],
  },
};

/// A signed-in user who finished onboarding (the app opens on Home).
const testUser = StoredUser(id: '11111111-1111-4111-8111-111111111111', onboardingStep: 'done', displayName: 'Aarav');

/// What the auth endpoints return.
Map<String, Object?> authSession(StoredUser user, {bool isNew = false, String access = 'access-2', String refresh = 'refresh-2'}) => {
  'accessToken': access,
  'accessTokenExpiresAt': '2026-12-01T00:15:00.000Z',
  'refreshToken': refresh,
  'refreshTokenExpiresAt': '2026-12-31T00:00:00.000Z',
  'user': {'id': user.id, 'isNew': isNew, 'onboardingStep': user.onboardingStep, 'displayName': user.displayName},
};

bool isPath(RequestOptions o, String path) => o.path.endsWith(path);

AppDatabase memoryDb() => AppDatabase(NativeDatabase.memory());

/// The whole app with a fake API, an in-memory database and a fixed installed version.
Future<({FakeAdapter adapter, AppDatabase db, ProviderContainer container, FakeRealtimeTransport realtime})> pumpVibraApp(
  WidgetTester tester, {
  required FakeResponse Function(RequestOptions) server,
  String installedVersion = '1.0.0',
  TargetPlatform platform = TargetPlatform.android,
  AppDatabase? db,
  Env env = devEnv,
  PushBackend? pushBackend,
  StoredUser? signedInAs = testUser,
  SecureStore? store,
  SocialSignIn? social,
  FakeResponse Function()? refresh,
  Future<void>? Function(RequestOptions)? hold,
  Future<bool> Function(Uri)? linkOpener,
  FakeRealtimeTransport? realtime,
  LocationSource? location,

  /// Answers GET /discover and /discover/count (D-04) and GET /me/picks (R-02); by default empty.
  FakeResponse Function(RequestOptions)? discover,

  /// Answers /chats, /requests and chat calls (C-03); by default no chats and no requests.
  FakeResponse Function(RequestOptions)? chats,

  /// Answers /feed/*, /posts and /users/{id}/posts (E-04); by default empty pages.
  FakeResponse Function(RequestOptions)? posts,

  /// Answers /notifications (S-05); by default none and nothing unread.
  FakeResponse Function(RequestOptions)? notifications,

  /// Answers GET /me/achievements (E-08); by default no badges.
  FakeResponse Function(RequestOptions)? achievements,

  /// Any other provider overrides a test needs.
  List<Override> overrides = const [],
}) async {
  final socket = realtime ?? FakeRealtimeTransport();
  final secure = store ?? SecureStore(MemorySecureKeyValue());
  if (store == null && signedInAs != null) {
    await secure.writeTokens(const AuthTokens(accessToken: 'access-1', refreshToken: 'refresh-1'));
    await secure.writeUser(signedInAs);
  }
  // POST /auth/refresh (the launch check) answers [refresh], by default a renewed session for the saved user.
  final adapter = FakeAdapter((o) {
    if (isPath(o, 'auth/refresh')) {
      return refresh?.call() ?? (signedInAs == null ? const FakeResponse(401) : FakeResponse(200, authSession(signedInAs)));
    }
    if (RegExp(r'/(chats|requests)(/|$)|/me/soulmate$').hasMatch(o.path)) {
      return chats?.call(o) ?? const FakeResponse(200, {'items': [], 'nextCursor': null});
    }
    if (RegExp(r'/feed/|/posts(/|$)|/users/[^/]+/posts$|/comments/|/me/saved$|/hashtags/|/search$|/challenges$').hasMatch(o.path)) {
      return posts?.call(o) ?? const FakeResponse(200, {'items': [], 'nextCursor': null});
    }
    if (RegExp(r'/notifications(/|$)|/me/notification-settings$').hasMatch(o.path)) {
      return notifications?.call(o) ??
          (o.path.endsWith('/unread') || o.path.endsWith('/read')
              ? const FakeResponse(200, {'unread': 0})
              : const FakeResponse(200, {'items': [], 'nextCursor': null}));
    }
    if (o.path.endsWith('/me/achievements')) {
      return achievements?.call(o) ?? const FakeResponse(200, {'unlocked': 0, 'total': 0, 'items': []});
    }
    if (o.path.contains('/discover') || o.path.endsWith('/me/picks')) {
      return discover?.call(o) ??
          (o.path.endsWith('/me/picks')
              ? const FakeResponse(200, {'day': '2026-12-08', 'items': []})
              : isPath(o, 'discover/count')
              ? const FakeResponse(200, {'count': 0})
              : const FakeResponse(200, {'items': [], 'nextCursor': null, 'count': 0}));
    }
    return server(o);
  });
  adapter.hold = hold;
  final database = db ?? memoryDb();
  final container = ProviderContainer(
    // No automatic retry by default (a fake server without a route would leave a retry timer
    // pending); providers with their own retry (retryOnlyTransient) keep it.
    retry: (_, _) => null,
    overrides: [
      envProvider.overrideWithValue(env),
      // H-05: no 60 s batch timer in widget tests (they flush by hand).
      analyticsIntervalProvider.overrideWithValue(null),
      analyticsRunnerProvider.overrideWith((ref) {}),
      databaseProvider.overrideWithValue(database),
      secureStoreProvider.overrideWithValue(secure),
      httpAdapterProvider.overrideWithValue(adapter),
      if (social != null) socialSignInProvider.overrideWithValue(social),
      if (linkOpener != null) legalLinkOpenerProvider.overrideWithValue(linkOpener),
      appVersionProvider.overrideWith((_) async => installedVersion),
      platformProvider.overrideWithValue(platform),
      if (pushBackend != null) pushBackendProvider.overrideWithValue(pushBackend),
      realtimeTransportProvider.overrideWithValue(socket),
      if (location != null) locationSourceProvider.overrideWithValue(location),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const VibraApp()));
  await settle(tester);
  return (adapter: adapter, db: database, container: container, realtime: socket);
}

/// Like pumpAndSettle, for screens with looping loaders (they never settle): pumps for a while.
Future<void> settle(WidgetTester tester, {int frames = 20}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Wraps a widget in the app theme and strings for widget tests.
Widget themed(Widget child, {Brightness brightness = Brightness.light}) => VibraTestApp(brightness: brightness, child: child);

class VibraTestApp extends StatelessWidget {
  const VibraTestApp({super.key, required this.child, this.brightness = Brightness.light});
  final Widget child;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: vibraThemeFor(brightness),
    home: Scaffold(body: child),
  );
}
