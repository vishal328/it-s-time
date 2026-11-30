// Splash routing: what the app opens on launch for each kind of saved session.
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:vibra_app/features/auth/presentation/welcome_screen.dart';
import 'package:vibra_app/features/dev/component_gallery.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/dev/session_test_screen.dart';
import 'package:vibra_app/features/onboarding/presentation/onboarding_page.dart';

import '../helpers.dart';

FakeResponse config(RequestOptions _) => FakeResponse(200, publicConfig());

void main() {
  testWidgets('no saved session: Welcome', (tester) async {
    final app = await pumpVibraApp(tester, server: config, signedInAs: null);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(app.adapter.requests.where((r) => isPath(r, 'auth/refresh')), isEmpty);
  });

  testWidgets('valid session, onboarding done: renews the tokens and opens Home', (tester) async {
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'access-1', refreshToken: 'refresh-1'));
    await store.writeUser(testUser);
    final app = await pumpVibraApp(tester, server: config, store: store);
    expect(find.byType(ComponentGallery), findsOneWidget);
    final refresh = app.adapter.requests.singleWhere((r) => isPath(r, 'auth/refresh'));
    expect(refresh.data, contains('refresh-1'));
    expect(refresh.headers['Authorization'], isNull);
    final tokens = await store.readTokens();
    expect((tokens!.accessToken, tokens.refreshToken), ('access-2', 'refresh-2'));
  });

  testWidgets('onboarding unfinished: opens the step the server reports (not the stale saved one)', (tester) async {
    const saved = StoredUser(id: 'u2', onboardingStep: 'details');
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    await store.writeUser(saved);
    final app = await pumpVibraApp(
      tester,
      server: config,
      store: store,
      signedInAs: saved,
      refresh: () => FakeResponse(200, authSession(const StoredUser(id: 'u2', onboardingStep: 'tags'))),
    );
    expect(find.byWidgetPredicate((w) => w is OnboardingPage && w.step == 'tags'), findsOneWidget);
    expect(app.container.read(sessionProvider).user!.onboardingStep, 'tags');
    expect((await store.readUser())!.onboardingStep, 'tags');
  });

  testWidgets('the server ended the session (401): Welcome and the tokens are gone', (tester) async {
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    await store.writeUser(testUser);
    await pumpVibraApp(
      tester,
      server: config,
      store: store,
      refresh: () => const FakeResponse(401, {'code': 'REFRESH_TOKEN_REUSED', 'message': 'Sign in again', 'details': null}),
    );
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(await store.readTokens(), isNull);
    expect(await store.readUser(), isNull);
  });

  testWidgets('a banned user (403 on refresh) is signed out too', (tester) async {
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    await store.writeUser(testUser);
    await pumpVibraApp(
      tester,
      server: config,
      store: store,
      refresh: () => const FakeResponse(403, {'code': 'ACCOUNT_BANNED', 'message': 'banned', 'details': null}),
    );
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('API unreachable on launch: keeps the session and opens the saved screen', (tester) async {
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    await store.writeUser(testUser);
    final app = await pumpVibraApp(
      tester,
      server: config,
      store: store,
      refresh: () => const FakeResponse(503, {'code': 'SERVICE_UNAVAILABLE', 'message': '', 'details': null}),
    );
    expect(find.byType(ComponentGallery), findsOneWidget);
    expect(await store.readTokens(), isNotNull);
    expect(app.container.read(sessionProvider).status, SessionStatus.signedIn);
  });

  testWidgets('signing out from the dev session screen returns to Welcome', (tester) async {
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    await store.writeUser(const StoredUser(id: 'u3', onboardingStep: 'vibe'));
    final app = await pumpVibraApp(
      tester,
      server: (o) => isPath(o, 'config') ? FakeResponse(200, publicConfig()) : const FakeResponse(204),
      store: store,
      signedInAs: const StoredUser(id: 'u3', onboardingStep: 'vibe'),
    );
    expect(find.byWidgetPredicate((w) => w is OnboardingPage && w.step == 'vibe'), findsOneWidget);
    app.container.read(routerProvider).push('/dev/session');
    await settle(tester);
    expect(find.byType(SessionTestScreen), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await settle(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(await store.readTokens(), isNull);
    // The token renewed at launch.
    final logout = app.adapter.requests.singleWhere((r) => isPath(r, 'auth/logout'));
    expect(logout.data, contains('"refreshToken":"refresh-2"'));
  });
}
