// P-05: S07 against a fake server, share links (/u/{username}) and links opened before sign-in.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:vibra_app/features/profile/presentation/user_profile_screen.dart';

import '../helpers.dart';
import '../explore/explore_test.dart' show postJson;
import '../onboarding/onboarding_flow_test.dart' show FakeOnboarding, tapKey;

const omarId = '33333333-3333-4333-8333-333333333333';
Map<String, Object?> omar() => {
  'id': omarId,
  'handle': 'omar.k',
  'displayName': 'Omar', 'verified': false,
  'age': 27,
  'bio': 'Coffee first ☕',
  'city': 'Pune',
  'country': {'code': 'IN', 'name': 'India', 'flag': '🇮🇳'},
  'avatar': {'body': 'tall', 'color': '#93C5FD', 'eyes': 'big', 'mouth': 'o', 'top': 'none', 'extra': 'none', 'bg': '#DBEAFE'},
  'vibe': {'key': 'deep-talks', 'emoji': '🌙', 'label': 'Deep Talks', 'expiresAt': '2026-12-01T10:00:00.000Z'},
  'counters': {'followers': 41, 'following': 9, 'posts': 3},
  // Man (identity, shown), Pop and Rock (music); Pop is shared with the viewer.
  'tagIds': [1, 10, 11],
  'commonTagIds': [10],
  'isFollowing': false,
  'followsYou': false,
  'isMe': false,
};

FakeResponse Function(RequestOptions) server({List<String>? seen}) => (o) {
  seen?.add(o.path);
  if (isPath(o, 'config')) return FakeResponse(200, publicConfig());
  if (isPath(o, 'catalog/tags')) return FakeResponse(200, FakeOnboarding.tagCatalog());
  if (isPath(o, 'users/by-handle/omar.k') || isPath(o, 'users/$omarId')) return FakeResponse(200, omar());
  return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'No such person', 'details': null});
};

void main() {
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

  testWidgets('S07 opens on Posts; the "tags in common" line switches to their tags', (tester) async {
    final app = await pumpVibraApp(tester, server: server());
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    expect(find.byKey(const Key('user-tags')), findsNothing);
    await tapKey(tester, 'user-common');
    expect(find.byKey(const Key('user-tags')), findsOneWidget);
    // Pop is shared: once on top with what you share, once in its category.
    expect(find.text('Pop'), findsNWidgets(2));
  });

  testWidgets('S07: their posts list without a Follow chip on each card (the profile has one)', (tester) async {
    final base = server();
    final app = await pumpVibraApp(
      tester,
      server: base,
      posts: (RequestOptions o) => FakeResponse(200, {
        'items': [postJson('o1', text: 'Morning run', name: 'Omar')],
        'nextCursor': null,
      }),
    );
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    expect(find.byKey(const ValueKey('profile-card-o1')), findsOneWidget);
    expect(find.byKey(const Key('post-follow-$omarId')), findsNothing);
  });

  testWidgets('S07: someone who follows you gets "Follow back"', (tester) async {
    final base = server();
    final app = await pumpVibraApp(
      tester,
      server: (RequestOptions o) => isPath(o, 'users/$omarId') ? FakeResponse(200, {...omar(), 'followsYou': true}) : base(o),
    );
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    expect(find.descendant(of: find.byKey(const Key('user-follow')), matching: find.text('Follow back')), findsOneWidget);
  });

  testWidgets('S07: their Tags tab starts with the tags you share', (tester) async {
    final app = await pumpVibraApp(tester, server: server());
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    await tapKey(tester, 'user-tab-tags');
    final shared = find.byKey(const Key('user-tags-common'));
    expect(find.descendant(of: shared, matching: find.text('Pop')), findsOneWidget);
    expect(find.descendant(of: shared, matching: find.text('Rock')), findsNothing);
    expect(tester.getTopLeft(shared).dy, lessThan(tester.getTopLeft(find.text('Rock')).dy));
  });

  testWidgets('S07: a long bio is folded with "… See more" inline, and "See less" folds it back', (tester) async {
    final base = server();
    final app = await pumpVibraApp(
      tester,
      server: (RequestOptions o) => isPath(o, 'users/$omarId')
          ? FakeResponse(200, {...omar(), 'bio': List.filled(12, 'Coffee first, then long walks by the sea.').join(' ')})
          : base(o),
    );
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    // Folded: the text ends with "… See more" inline; tapping opens it, and "See less" folds it again.
    final bio = find.byKey(const Key('fold-toggle'));
    expect(find.descendant(of: bio, matching: find.textContaining('… See more', findRichText: true)), findsOneWidget);
    await tapKey(tester, 'fold-toggle');
    expect(find.descendant(of: bio, matching: find.textContaining('See less', findRichText: true)), findsOneWidget);
    await tapKey(tester, 'fold-toggle');
    expect(find.descendant(of: bio, matching: find.textContaining('… See more', findRichText: true)), findsOneWidget);
  });

  testWidgets('S07: someone with no posts opens on their tags', (tester) async {
    final base = server();
    final app = await pumpVibraApp(
      tester,
      server: (RequestOptions o) => isPath(o, 'users/$omarId')
          ? FakeResponse(200, {
              ...omar(),
              'counters': {'followers': 41, 'following': 9, 'posts': 0},
            })
          : base(o),
    );
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    expect(find.byKey(const Key('user-tags')), findsOneWidget);
  });

  testWidgets('S07 shows the person, the tags you share, their shown identity, and copies the link', (tester) async {
    final app = await pumpVibraApp(tester, server: server());
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    expect(find.byType(UserProfileScreen), findsOneWidget);
    expect(find.text('🇮🇳 Omar, 27'), findsOneWidget);
    expect(find.byKey(const Key('gender-m')), findsOneWidget);
    expect(find.text('Man'), findsWidgets);
    expect(find.text('@omar.k'), findsOneWidget);
    expect(find.text('Pune, India'), findsOneWidget);
    expect(find.textContaining('Deep Talks', findRichText: true), findsOneWidget);
    expect(find.text('41'), findsOneWidget);
    // Posts is both a count in the band and the first tab.
    expect(find.text('Posts'), findsNWidgets(2));
    expect(find.textContaining('1 tag in common'), findsOneWidget);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await tester.tap(find.byKey(const Key('user-more')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('user-share')));
    await settle(tester);
    expect(copied, 'https://vibra.zgram.org/u/omar.k');
    expect(find.text('Profile link copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a share link (/u/{username}) opens the profile by username', (tester) async {
    final seen = <String>[];
    final app = await pumpVibraApp(tester, server: server(seen: seen));
    app.container.read(routerProvider).go('/u/omar.k');
    await settle(tester);
    expect(find.byType(UserProfileScreen), findsOneWidget);
    expect(find.text('🇮🇳 Omar, 27'), findsOneWidget);
    expect(seen.where((p) => p.contains('users/by-handle/omar.k')), hasLength(1));
  });

  testWidgets('a link to someone who is not available says so', (tester) async {
    final app = await pumpVibraApp(tester, server: server());
    app.container.read(routerProvider).go('/u/nobody');
    await settle(tester);
    expect(find.text("This profile isn't available"), findsOneWidget);
  });

  testWidgets('a link opened while signed out opens after sign-in', (tester) async {
    final app = await pumpVibraApp(tester, server: server(), signedInAs: null, refresh: () => FakeResponse(200, authSession(testUser)));
    app.container.read(routerProvider).go('/u/omar.k');
    await settle(tester);
    expect(find.byType(UserProfileScreen), findsNothing);
    // Sign in (as if from Welcome): the remembered link opens.
    final store = app.container.read(secureStoreProvider);
    await store.writeTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    await store.writeUser(testUser);
    // Not awaited: under fake async the refresh call only finishes while settle pumps.
    unawaited(app.container.read(sessionProvider.notifier).restore());
    await settle(tester);
    expect(find.byType(UserProfileScreen), findsOneWidget);
    expect(find.text('🇮🇳 Omar, 27'), findsOneWidget);
  });

  test('pending links: kept while signed out or onboarding, then opened once', () {
    final pending = PendingLink();
    const out = Session.signedOut;
    const onboarding = Session.signedIn(StoredUser(id: 'u', onboardingStep: 'tags'));
    const done = Session.signedIn(StoredUser(id: 'u', onboardingStep: 'done'));
    expect(redirectFor(launch: LaunchStatus.ready, session: out, location: '/u/omar.k', pending: pending), Routes.welcome);
    expect(pending.location, '/u/omar.k');
    expect(redirectFor(launch: LaunchStatus.ready, session: onboarding, location: '/welcome', pending: pending), '/onboarding/tags');
    expect(redirectFor(launch: LaunchStatus.ready, session: done, location: '/onboarding/permissions', pending: pending), isNull);
    expect(redirectFor(launch: LaunchStatus.ready, session: done, location: '/', pending: pending), '/u/omar.k');
    expect(pending.location, isNull);
    expect(redirectFor(launch: LaunchStatus.ready, session: done, location: '/', pending: pending), isNull);
  });
}
