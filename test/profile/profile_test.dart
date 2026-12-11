import 'dart:async';
// P-04: S14, S16 and S31 against a fake server that keeps a profile; offline edits wait and sync.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:vibra_app/features/profile/data/me_controller.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/profile/presentation/edit_profile_screen.dart';
import 'package:vibra_app/features/profile/presentation/my_profile_screen.dart';

import '../helpers.dart';
import '../onboarding/onboarding_flow_test.dart' show FakeOnboarding;

class FakeProfile {
  Map<String, Object?> me = {
    'id': testUser.id,
    'handle': 'aarav204',
    'displayName': 'Aarav',
    'verified': false,
    'bio': 'New here, say hi 👋',
    'country': {'code': 'IN', 'name': 'India', 'flag': '🇮🇳'},
    'avatar': {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'},
    'vibe': null,
    'onboardingStep': 'done',
    'dateOfBirth': '2000-05-17',
    'age': 26,
    'gender': 'man',
    'counters': {'followers': 12, 'following': 3, 'posts': 0, 'visitors': 7},
    'tagIds': [1, 10],
    'privateTagsVisible': {'identity': false},
    'usernameChangeableAt': null,
    'newVisitors': 0,
    'announcements': <Map<String, Object?>>[],
    'location': null,
  };
  final writes = <String>[];
  final bodies = <Object?>[];
  bool offline = false;
  FakeResponse? refuse;

  FakeResponse call(RequestOptions o) {
    if (isPath(o, 'config')) return FakeResponse(200, publicConfig());
    if (isPath(o, 'catalog/tags')) return FakeResponse(200, FakeOnboarding.tagCatalog());
    if (isPath(o, 'catalog/countries')) {
      return const FakeResponse(200, {
        'items': [
          {'code': 'IN', 'name': 'India', 'flag': '🇮🇳'},
          {'code': 'JP', 'name': 'Japan', 'flag': '🇯🇵'},
        ],
      });
    }
    if (offline) throw DioException.connectionError(requestOptions: o, reason: 'offline');
    if (isPath(o, '/me') && o.method == 'GET') return FakeResponse(200, me);
    final body = o.data is String ? jsonDecode(o.data as String) : o.data;
    if (o.method != 'GET') {
      writes.add('${o.method} ${o.path}');
      bodies.add(body);
      if (refuse != null) {
        final r = refuse!;
        refuse = null;
        return r;
      }
    }
    final b = (body as Map?)?.cast<String, Object?>() ?? {};
    if (isPath(o, '/me') && o.method == 'PATCH') {
      for (final k in ['displayName', 'handle', 'bio']) {
        if (b.containsKey(k)) me[k] = k == 'bio' && (b[k] as String).isEmpty ? null : b[k];
      }
      if (b['countryCode'] == 'JP') me['country'] = {'code': 'JP', 'name': 'Japan', 'flag': '🇯🇵'};
    } else if (isPath(o, 'me/tags')) {
      me['tagIds'] = b['tagIds'];
    } else if (isPath(o, 'me/tag-visibility')) {
      me['privateTagsVisible'] = {...(me['privateTagsVisible']! as Map), ...b};
    } else if (isPath(o, 'me/location')) {
      me['location'] = o.method == 'DELETE' ? null : {...b, 'updatedAt': '2026-11-30T09:00:00.000Z'};
    } else if (isPath(o, 'me/vibe')) {
      me['vibe'] = b['vibeKey'] == null
          ? null
          : {'key': b['vibeKey'], 'emoji': '🌙', 'label': 'Deep Talks', 'expiresAt': '2026-12-01T10:00:00.000Z'};
    }
    return FakeResponse(200, me);
  }
}

Future<({FakeProfile server, dynamic app})> openProfile(WidgetTester tester, {FakeProfile? server}) async {
  final s = server ?? FakeProfile();
  final app = await pumpVibraApp(tester, server: s.call);
  app.container.read(routerProvider).push(Routes.profile);
  await settle(tester);
  return (server: s, app: app);
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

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

  testWidgets('S14: no bio yet shows "+ Add a bio", which opens Edit profile', (tester) async {
    final server = FakeProfile();
    server.me = {...server.me, 'bio': null};
    await openProfile(tester, server: server);
    expect(find.text('+ Add a bio'), findsOneWidget);
    await tapKey(tester, 'profile-add-bio');
    expect(find.byKey(const Key('edit-bio')), findsOneWidget);
  });

  testWidgets('S14: the bar always shows your @handle, even scrolled down', (tester) async {
    await openProfile(tester);
    final handle = find.descendant(of: find.byKey(const Key('profile-bar')), matching: find.text('@aarav204'));
    expect(handle, findsOneWidget);
    await tester.drag(find.byType(NestedScrollView), const Offset(0, -400));
    await settle(tester);
    expect(handle, findsOneWidget);
  });

  testWidgets('S14: Share copies your profile link', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await openProfile(tester);
    await tapKey(tester, 'my-share');
    expect(copied, 'https://vibra.zgram.org/u/aarav204');
    expect(find.text('Profile link copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('another person signing in on this phone sees their own profile, not the last one', (tester) async {
    final profile = FakeProfile();
    var second = false;
    final app = await pumpVibraApp(
      tester,
      server: (RequestOptions o) {
        if (isPath(o, 'auth/dev-login')) {
          second = true;
          return FakeResponse(200, authSession(const StoredUser(id: 'u2', onboardingStep: 'done')));
        }
        if (second && o.method == 'GET' && isPath(o, 'me')) {
          return FakeResponse(200, {...profile.me, 'id': 'u2', 'displayName': 'Riya'});
        }
        return profile.call(o);
      },
    );
    await settle(tester);
    // Read inside the test's own pumping (awaiting the futures directly would wait on frames forever).
    app.container.listen(meProvider, (_, _) {});
    await settle(tester);
    expect(app.container.read(meProvider).value?.me.displayName, 'Aarav');
    unawaited(
      app.container
          .read(sessionProvider.notifier)
          .signOut()
          .then((_) => app.container.read(sessionProvider.notifier).devLogin('riya@example.com')),
    );
    await settle(tester);
    await settle(tester);
    expect(app.container.read(meProvider).value?.me.displayName, 'Riya');
  });

  testWidgets('S14 shows the profile, counters and tags with "Only you" on hidden private ones', (tester) async {
    await openProfile(tester);
    expect(find.byType(MyProfileScreen), findsOneWidget);
    expect(find.text('Aarav'), findsOneWidget);
    expect(find.text('@aarav204'), findsOneWidget);
    expect(find.text('🇮🇳 India'), findsOneWidget);
    expect(find.text('New here, say hi 👋'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Visitors'), findsOneWidget);
    expect(find.text('+ Set your vibe'), findsOneWidget);
    // The tags sit under the Tags tab (Posts is the first one).
    await tester.tap(find.byKey(const Key('my-tab-tags')));
    await settle(tester);
    expect(find.text('Only you'), findsOneWidget);
    expect(find.text('Pop'), findsOneWidget);
  });

  testWidgets('the status bar icons are white over the profile gradient', (tester) async {
    await openProfile(tester);
    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.ancestor(of: find.byKey(const Key('profile-bar')), matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>)).first,
    );
    expect(region.value.statusBarIconBrightness, Brightness.light);
    expect(region.value.statusBarBrightness, Brightness.dark);
  });

  testWidgets('the vibe sheet sets and removes the vibe', (tester) async {
    final r = await openProfile(tester);
    await tapKey(tester, 'profile-vibe');
    expect(find.text('Set your vibe'), findsOneWidget);
    // A swipeable row of cards; a dot brings its vibe to the middle, and Set uses the middle one.
    expect(find.byKey(const Key('vibe-carousel')), findsOneWidget);
    await tester.tap(find.byKey(const Key('vibe-dot-deep-talks')));
    await settle(tester);
    expect(find.text('Let’s talk about real things'), findsOneWidget);
    await tapKey(tester, 'vibe-set');
    // The pill now shows the vibe (the closing sheet may still list it too).
    expect(
      find.descendant(of: find.byKey(const Key('profile-vibe')), matching: find.textContaining('Deep Talks', findRichText: true)),
      findsOneWidget,
    );
    expect(r.server.bodies.last, {'vibeKey': 'deep-talks'});
    await tester.pump(const Duration(seconds: 3));
    await tapKey(tester, 'profile-vibe');
    // It opens on the vibe you have now.
    expect(find.byKey(const Key('vibe-current')), findsOneWidget);
    await tapKey(tester, 'vibe-remove');
    expect(r.server.bodies.last, {'vibeKey': null});
    expect(find.text('+ Set your vibe'), findsOneWidget);
  });

  testWidgets('the vibe cards: a swipe brings the next vibe to the middle; tapping a side card brings it there', (tester) async {
    final r = await openProfile(tester);
    await tapKey(tester, 'profile-vibe');
    // Opens on the first vibe (none set yet): Set would use it.
    await tester.drag(find.byKey(const Key('vibe-carousel')), const Offset(-300, 0));
    await settle(tester);
    await tapKey(tester, 'vibe-set');
    expect(r.server.bodies.last, {'vibeKey': 'deep-talks'});
    await tester.pump(const Duration(seconds: 3));

    await tapKey(tester, 'profile-vibe');
    // Opens on Deep Talks (yours now); tapping Wanna Chat at the side brings it to the middle, a
    // second tap sets it.
    // Only its edge shows at the side: tap there.
    await tester.tapAt(tester.getRect(find.byKey(const Key('vibe-wanna-chat'))).centerRight - const Offset(12, 0));
    await settle(tester);
    expect(r.server.bodies.last, {'vibeKey': 'deep-talks'});
    await tester.tap(find.byKey(const Key('vibe-wanna-chat')));
    await settle(tester);
    expect(r.server.bodies.last, {'vibeKey': 'wanna-chat'});
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('Edit profile: Back changes nothing; Save sends only what changed', (tester) async {
    final r = await openProfile(tester);
    await tapKey(tester, 'profile-edit');
    expect(find.byType(EditProfileScreen), findsOneWidget);
    await tester.enterText(find.byKey(const Key('edit-name')), 'Someone Else');
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(r.server.writes, isEmpty);
    expect(find.text('Aarav'), findsOneWidget);

    await tapKey(tester, 'profile-edit');
    expect(find.text('Aarav'), findsWidgets);
    await tester.enterText(find.byKey(const Key('edit-bio')), 'Chai and cricket');
    await tapKey(tester, 'edit-country');
    await tapKey(tester, 'country-JP');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(r.server.writes, ['PATCH /me']);
    expect(r.server.bodies.single, {'bio': 'Chai and cricket', 'countryCode': 'JP'});
    expect(find.byType(MyProfileScreen), findsOneWidget);
    expect(find.text('Chai and cricket'), findsOneWidget);
    // The band may have scrolled under the bar while editing.
    expect(find.text('🇯🇵 Japan', skipOffstage: false), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('offline: edits show at once, wait, and sync when the API answers', (tester) async {
    final r = await openProfile(tester);
    r.server.offline = true;
    await tapKey(tester, 'profile-edit');
    await tester.enterText(find.byKey(const Key('edit-name')), 'Ravi');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Ravi'), findsOneWidget);
    expect(r.server.writes, isEmpty);
    await tester.pump(const Duration(seconds: 3));

    r.server.offline = false;
    // Pull to refresh starts from the very top (opening the editor may have scrolled a little).
    final list = find.descendant(of: find.byType(MyProfileScreen), matching: find.byType(Scrollable)).first;
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.drag(list, const Offset(0, 400));
    await tester.pump();
    await settle(tester, frames: 40);
    expect(r.server.writes, ['PATCH /me']);
    expect(r.server.me['displayName'], 'Ravi');
    expect(find.text('Ravi'), findsOneWidget);
  });

  testWidgets('a refused edit is undone and explained', (tester) async {
    final server = FakeProfile()..refuse = const FakeResponse(409, {'code': 'USERNAME_TAKEN', 'message': '', 'details': null});
    await openProfile(tester, server: server);
    await tapKey(tester, 'profile-edit');
    await tester.enterText(find.byKey(const Key('edit-handle')), 'sam_k');
    await tester.tap(find.text('Save'));
    // The toast lasts 1.8 s: look while it is up.
    var seen = false;
    for (var i = 0; i < 30 && !seen; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      seen = find.text('That username is taken.').evaluate().isNotEmpty;
    }
    expect(seen, isTrue);
    await settle(tester, frames: 40);
    expect(find.text('@aarav204', skipOffstage: false), findsWidgets);
    expect(find.text('🇮🇳 India', skipOffstage: false), findsWidgets);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('S31: the category grid, the per-category limit, saving keeps other tags, visibility', (tester) async {
    final r = await openProfile(tester);
    await tapKey(tester, 'my-tab-tags');
    await tapKey(tester, 'profile-tags-edit');
    expect(find.textContaining('Private · 1 tags'), findsOneWidget);
    await tapKey(tester, 'cat-music');
    expect(find.text('1/2 selected'), findsOneWidget);
    await tapKey(tester, 'tag-11');
    await tapKey(tester, 'tag-12');
    expect(find.text('Max 2 tags in this category'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(r.server.bodies.last, {
      'tagIds': [1, 10, 11],
    });

    await tapKey(tester, 'cat-identity');
    expect(find.byKey(const Key('private-note')), findsOneWidget);
    await tapKey(tester, 'visibility-link');
    await tapKey(tester, 'visibility-switch');
    expect(r.server.bodies.last, {'identity': true});
  });
}
