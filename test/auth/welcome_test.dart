// S01 Welcome: buttons follow the config, each method signs in for real (fake SDKs, fake API), the
// email button exists only in dev, and the legal links open the config URLs.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/auth/social_sign_in.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:vibra_app/features/auth/presentation/welcome_screen.dart';
import 'package:vibra_app/features/home/home_shell.dart';
import 'package:vibra_app/features/onboarding/presentation/onboarding_page.dart';

import '../core/push_service_test.dart' show FakePushBackend;
import '../helpers.dart';

class FakeSocial implements SocialSignIn {
  String? googleToken = 'google-id-token';
  AppleCredential? appleCredential = const AppleCredential(idToken: 'apple-id-token', rawNonce: 'raw-nonce', givenName: 'Meera');
  Object? error;
  var calls = 0;

  @override
  Future<String?> google() async {
    calls++;
    if (error != null) throw error!;
    return googleToken;
  }

  @override
  Future<AppleCredential?> apple() async {
    calls++;
    if (error != null) throw error!;
    return appleCredential;
  }

  var signedOut = 0;

  @override
  Future<void> signOut() async => signedOut++;
}

const newUser = StoredUser(id: '22222222-2222-4222-8222-222222222222', onboardingStep: 'details');

Map<String, Object?> body(RequestOptions r) => jsonDecode(r.data as String) as Map<String, Object?>;

/// Config with [login], sign-in endpoints answering [answer].
FakeResponse Function(RequestOptions) api({
  Map<String, bool> login = const {'google': true, 'apple': true, 'email': false},
  FakeResponse? answer,
}) => (o) {
  if (isPath(o, 'config')) return FakeResponse(200, publicConfig(login: login));
  if (isPath(o, 'devices')) {
    return const FakeResponse(200, {
      'id': 'd',
      'deviceId': 'x',
      'platform': 'android',
      'pushTokenRegistered': true,
      'appVersion': '1.0.0',
      'lastSeenAt': '2026-11-30T00:00:00.000Z',
    });
  }
  return answer ?? FakeResponse(200, authSession(newUser, isNew: true));
};

void main() {
  // The prototype's phone: 390 x 844.
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('shows the prototype copy and only the methods switched on', (tester) async {
    await pumpVibraApp(tester, server: api(), signedInAs: null);
    expect(find.text('Feel the vibe. Make friends worldwide.'), findsOneWidget);
    expect(find.text('Chat with anyone — no follow needed.'), findsOneWidget);
    expect(find.byKey(const Key('welcome-apple')), findsOneWidget);
    expect(find.byKey(const Key('welcome-google')), findsOneWidget);
    expect(find.byType(FloatingAvatars), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Android offers Google only (Sign in with Apple is for iPhone)', (tester) async {
    await pumpVibraApp(tester, server: api(), signedInAs: null);
    expect(find.byKey(const Key('welcome-google')), findsOneWidget);
    expect(find.byKey(const Key('welcome-apple')), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a method switched off in the config has no button', (tester) async {
    await pumpVibraApp(tester, server: api(login: {'google': false, 'apple': true, 'email': false}), signedInAs: null);
    expect(find.byKey(const Key('welcome-google')), findsNothing);
    expect(find.byKey(const Key('welcome-apple')), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('email login: always in debug builds, even with the config switch off; never in release', (tester) async {
    const all = {'google': true, 'apple': true, 'email': true};
    await pumpVibraApp(
      tester,
      server: api(login: all),
      signedInAs: null,
      env: prodEnv,
    );
    expect(find.byKey(const Key('welcome-email')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await pumpVibraApp(tester, server: api(), signedInAs: null);
    expect(find.byKey(const Key('welcome-email')), findsOneWidget);
  });

  testWidgets('Google: signs in, saves the tokens, registers push and opens onboarding', (tester) async {
    final social = FakeSocial();
    final store = SecureStore(MemorySecureKeyValue());
    final push = FakePushBackend();
    final app = await pumpVibraApp(tester, server: api(), signedInAs: null, store: store, social: social, pushBackend: push);
    push.tokenCtl.add('fid-123');
    await settle(tester);
    await tester.tap(find.byKey(const Key('welcome-google')));
    await settle(tester);

    final signIn = app.adapter.requests.singleWhere((r) => isPath(r, 'auth/google'));
    expect(body(signIn)['idToken'], 'google-id-token');
    expect((body(signIn)['device'] as Map)['deviceId'], await store.deviceId());
    expect(signIn.headers['Authorization'], isNull);
    expect((await store.readTokens())!.refreshToken, 'refresh-2');
    expect(await store.readUser(), newUser);
    // F-10: this device and its FCM token, with the new access token.
    final device = app.adapter.requests.lastWhere((r) => isPath(r, 'devices'));
    expect(body(device)['pushToken'], 'fid-123');
    expect(device.headers['Authorization'], 'Bearer access-2');
    expect(find.byWidgetPredicate((w) => w is OnboardingPage && w.step == 'details'), findsOneWidget);
  });

  testWidgets('Apple: sends the raw nonce and the first-sign-in name; onboarded users go Home', (tester) async {
    final app = await pumpVibraApp(
      tester,
      server: api(answer: FakeResponse(200, authSession(testUser))),
      signedInAs: null,
      social: FakeSocial(),
    );
    await tester.tap(find.byKey(const Key('welcome-apple')));
    await settle(tester);
    final b = body(app.adapter.requests.singleWhere((r) => isPath(r, 'auth/apple')));
    expect(b['idToken'], 'apple-id-token');
    expect(b['nonce'], 'raw-nonce');
    expect(b['name'], {'givenName': 'Meera'});
    expect(find.byType(HomeShell), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('closing the Google sheet does nothing', (tester) async {
    final social = FakeSocial()..googleToken = null;
    final app = await pumpVibraApp(tester, server: api(), signedInAs: null, social: social);
    await tester.tap(find.byKey(const Key('welcome-google')));
    await settle(tester);
    expect(social.calls, 1);
    expect(app.adapter.requests.where((r) => isPath(r, 'auth/google')), isEmpty);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('a refused sign-in says why and stays on Welcome', (tester) async {
    final store = SecureStore(MemorySecureKeyValue());
    await pumpVibraApp(
      tester,
      server: api(answer: const FakeResponse(403, {'code': 'ACCOUNT_BANNED', 'message': 'banned', 'details': null})),
      signedInAs: null,
      store: store,
      social: FakeSocial(),
    );
    await tester.tap(find.byKey(const Key('welcome-google')));
    await settle(tester);
    expect(find.text('This account has been banned.'), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(await store.readTokens(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('an SDK failure shows the generic message', (tester) async {
    await pumpVibraApp(tester, server: api(), signedInAs: null, social: FakeSocial()..error = const SocialSignInException('x'));
    await tester.tap(find.byKey(const Key('welcome-apple')));
    await settle(tester);
    expect(find.text("Sign-in didn't work. Please try again."), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('dev email login', (tester) async {
    final app = await pumpVibraApp(tester, server: api(login: {'google': true, 'apple': true, 'email': true}), signedInAs: null);
    await tester.tap(find.byKey(const Key('welcome-email')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('dev-email')), 'not-an-email');
    await tester.tap(find.byKey(const Key('dev-email-submit')));
    await settle(tester);
    expect(find.text('Enter a valid email'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('dev-email')), 'tester@example.com');
    await tester.tap(find.byKey(const Key('dev-email-submit')));
    await settle(tester);
    expect(body(app.adapter.requests.singleWhere((r) => isPath(r, 'auth/dev-login')))['email'], 'tester@example.com');
    expect(find.byType(OnboardingPage), findsOneWidget);
  });

  testWidgets('Terms, Privacy and Community Guidelines open the config URLs', (tester) async {
    final opened = <Uri>[];
    await pumpVibraApp(
      tester,
      server: api(),
      signedInAs: null,
      linkOpener: (u) async {
        opened.add(u);
        return true;
      },
    );
    for (final word in ['Terms', 'Privacy', 'Community Guidelines']) {
      await tapSpan(tester, word);
    }
    expect(opened, [
      Uri.parse('https://vibra.test/terms'),
      Uri.parse('https://vibra.test/privacy'),
      Uri.parse('https://vibra.test/guidelines'),
    ]);
  });

  testWidgets('a link that cannot open says so', (tester) async {
    await pumpVibraApp(tester, server: api(), signedInAs: null, linkOpener: (_) async => false);
    await tapSpan(tester, 'Terms');
    await settle(tester);
    expect(find.text("That page couldn't be opened."), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}

/// Taps the middle of [text] inside the RichText that contains it (a link span).
Future<void> tapSpan(WidgetTester tester, String text) async {
  final finder = find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains(text));
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  final start = paragraph.text.toPlainText().indexOf(text);
  final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: start + text.length));
  await tester.tapAt(paragraph.localToGlobal(boxes.first.toRect().center));
  await tester.pump();
}
