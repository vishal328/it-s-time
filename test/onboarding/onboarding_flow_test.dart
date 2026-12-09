// A-04: S02–S05 and the notifications step against a fake server that keeps the onboarding state.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:vibra_app/features/avatar/vibra_avatar.dart';
import 'package:vibra_app/features/home/home_shell.dart';
import 'package:vibra_app/features/onboarding/presentation/avatar_screen.dart';
import 'package:vibra_app/features/onboarding/presentation/details_screen.dart';
import 'package:vibra_app/features/onboarding/presentation/permissions_screen.dart';
import 'package:vibra_app/features/onboarding/presentation/tags_screen.dart';
import 'package:vibra_app/features/onboarding/presentation/vibe_screen.dart';

import '../helpers.dart';

const starter = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};

class FakeOnboarding {
  FakeOnboarding({this.step = 'details', this.minTags = 0, Map<String, Object?>? avatar}) : avatar = avatar ?? Map.of(starter);
  String step;
  int minTags;
  Map<String, Object?> avatar;
  Map<String, Object?> details = {'displayName': null, 'dateOfBirth': null, 'gender': null, 'handle': null};
  List<int> tagIds = [];
  String? vibe;
  final patches = <Map<String, Object?>>[];
  FakeResponse? refuse;

  static const steps = ['details', 'avatar', 'tags', 'vibe', 'done'];
  void advance(String saved) {
    final next = steps[steps.indexOf(saved) + 1];
    if (steps.indexOf(next) > steps.indexOf(step)) step = next;
  }

  Map<String, Object?> get state => {
    'step': step,
    'details': details,
    'avatar': avatar,
    'tagIds': tagIds,
    'vibe': vibe == null ? null : {'key': vibe, 'emoji': '🌙', 'label': 'Deep Talks', 'expiresAt': '2026-12-01T10:00:00.000Z'},
    'vibes': [
      {'key': 'wanna-chat', 'emoji': '💬', 'label': 'Wanna Chat'},
      {'key': 'deep-talks', 'emoji': '🌙', 'label': 'Deep Talks'},
    ],
    'settings': {
      'minAge': 18,
      'minTags': minTags,
      'vibeHours': 24,
      'welcomeText': {'en': 'Welcome to Vibra, {name}! 🎉', 'hi': 'वाइब्रा में स्वागत है, {name}!'},
    },
  };

  static Map<String, Object?> tagCatalog() => {
    'version': 1,
    'language': 'en',
    'categories': [
      {
        'key': 'identity',
        'name': 'Identity',
        'emoji': '🪪',
        'isPrivate': true,
        'maxPerUser': 10,
        'inOnboarding': false,
        'onboardingOrder': null,
        'tags': [
          {'id': 1, 'key': 'man', 'label': 'Man'},
        ],
      },
      {
        'key': 'music',
        'name': 'Music',
        'emoji': '🎵',
        'isPrivate': false,
        'maxPerUser': 2,
        'inOnboarding': true,
        'onboardingOrder': 20,
        'tags': [
          {'id': 10, 'key': 'pop', 'label': 'Pop'},
          {'id': 11, 'key': 'rock', 'label': 'Rock'},
          {'id': 12, 'key': 'jazz', 'label': 'Jazz'},
        ],
      },
      {
        'key': 'intent',
        'name': 'Intent',
        'emoji': '🎯',
        'isPrivate': false,
        'maxPerUser': 10,
        'inOnboarding': true,
        'onboardingOrder': 10,
        'tags': [
          {'id': 20, 'key': 'friends', 'label': 'Making Friends'},
        ],
      },
    ],
  };

  FakeResponse call(RequestOptions o) {
    if (isPath(o, 'config')) return FakeResponse(200, publicConfig());
    if (isPath(o, 'catalog/tags')) return FakeResponse(200, tagCatalog());
    if (isPath(o, 'catalog/avatar-parts')) {
      return FakeResponse(200, {
        'version': 1,
        'parts': {
          for (final e in VibraAvatarKit.options.entries)
            e.key: [
              for (final v in e.value) {'value': v, 'premium': false},
            ],
        },
      });
    }
    if (isPath(o, 'me/onboarding') && o.method == 'GET') return FakeResponse(200, state);
    if (isPath(o, 'me/onboarding') && o.method == 'PATCH') {
      final b = (jsonDecode(o.data as String) as Map).cast<String, Object?>();
      patches.add(b);
      if (refuse != null) return refuse!;
      switch (b['step']) {
        case 'details':
          details = {'displayName': b['displayName'], 'dateOfBirth': b['dateOfBirth'], 'gender': b['gender'], 'handle': 'aarav204'};
        case 'avatar':
          avatar = (b['avatar']! as Map).cast<String, Object?>();
        case 'tags':
          tagIds = (b['tagIds']! as List).cast<int>();
        case 'vibe':
          vibe = b['vibeKey'] as String?;
      }
      advance(b['step']! as String);
      return FakeResponse(200, state);
    }
    return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': '', 'details': null});
  }
}

AvatarConfig shownAvatar(WidgetTester tester) => tester.widget<VibraAvatar>(find.byKey(const Key('ob-avatar'))).config;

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

  testWidgets('a new user goes through S02 to S05 and the notifications step, then Home', (tester) async {
    final server = FakeOnboarding();
    const user = StoredUser(id: 'new-user', onboardingStep: 'details');
    final app = await pumpVibraApp(tester, server: server.call, signedInAs: user);

    // S02 · details.
    expect(find.byType(DetailsScreen), findsOneWidget);
    expect(find.textContaining("Let's set you up"), findsOneWidget);
    expect(find.text('1/4'), findsOneWidget);
    expect(find.byKey(const Key('progress-1-on')), findsOneWidget);
    expect(find.byKey(const Key('progress-2-off')), findsOneWidget);
    expect(find.text('Select your date of birth'), findsOneWidget);
    await tapKey(tester, 'ob-continue');
    expect(find.text('Please enter a display name'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.enterText(find.byKey(const Key('ob-name')), 'Aarav');
    await tapKey(tester, 'ob-dob');
    await tapKey(tester, 'ob-dob-done');
    await settle(tester);
    await tapKey(tester, 'ob-gender-woman');
    await tapKey(tester, 'ob-continue');
    final details = server.patches.single;
    expect(details['displayName'], 'Aarav');
    expect(details['gender'], 'woman');
    expect(details['dateOfBirth'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(app.container.read(sessionProvider).user!.onboardingStep, 'avatar');

    // S03 · avatar: rolled once; Shuffle changes it; Back and forward keep it.
    expect(find.byType(AvatarStepScreen), findsOneWidget);
    expect(find.text('2/4'), findsOneWidget);
    final first = shownAvatar(tester);
    await tapKey(tester, 'ob-shuffle');
    await tester.pump(const Duration(milliseconds: 400));
    var rolled = shownAvatar(tester);
    for (var i = 0; i < 5 && rolled.key == first.key; i++) {
      await tapKey(tester, 'ob-shuffle');
      rolled = shownAvatar(tester);
    }
    expect(rolled.key, isNot(first.key));
    app.container.read(routerProvider).go('/onboarding/details');
    await settle(tester);
    app.container.read(routerProvider).go('/onboarding/avatar');
    await settle(tester);
    expect(shownAvatar(tester).key, rolled.key);
    await tapKey(tester, 'ob-avatar-ok');
    expect(server.patches.last, {'step': 'avatar', 'avatar': rolled.toJson()});

    // S04 · tags: onboarding categories in the admin's order, per-category limit.
    expect(find.byType(TagsStepScreen), findsOneWidget);
    expect(find.text('🎯 Intent'), findsOneWidget);
    expect(find.text('🪪 Identity'), findsNothing);
    expect(find.text('Continue · 0 tags'), findsOneWidget);
    await tapKey(tester, 'ob-tag-20');
    await tapKey(tester, 'ob-cat-music');
    expect(find.text('0/2 selected'), findsOneWidget);
    await tapKey(tester, 'ob-tag-10');
    await tapKey(tester, 'ob-tag-11');
    await tapKey(tester, 'ob-tag-12');
    expect(find.text('Max 2 tags in this category'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Continue · 3 tags'), findsOneWidget);
    await tapKey(tester, 'ob-tags-continue');
    expect(server.patches.last, {
      'step': 'tags',
      'tagIds': [10, 11, 20],
    });

    // S05 · vibe.
    expect(find.byType(VibeStepScreen), findsOneWidget);
    expect(find.text('Shown on your profile for 24 hours.'), findsOneWidget);
    await tapKey(tester, 'ob-vibe-deep-talks');
    await tapKey(tester, 'ob-finish');
    expect(server.patches.last, {'step': 'vibe', 'vibeKey': 'deep-talks'});

    // Notifications, then Home with the welcome toast.
    expect(find.byType(PermissionsScreen), findsOneWidget);
    // The preview of what notifications bring: a message, a follow and a like.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Hey! I think our vibes match'), findsOneWidget);
    expect(find.text('Started following you'), findsOneWidget);
    expect(find.text('Liked your post'), findsOneWidget);
    expect(find.text('Turn on notifications'), findsOneWidget);
    await tapKey(tester, 'ob-not-now');
    expect(find.byType(HomeShell), findsOneWidget);
    // The admin's welcome text, with the name.
    expect(find.textContaining('Welcome to Vibra, Aarav!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('quit at step 3, reopen: back on step 3 with the same avatar', (tester) async {
    const mine = {'body': 'tall', 'color': '#F87171', 'eyes': 'wink', 'mouth': 'o', 'top': 'sprout', 'extra': 'glasses', 'bg': '#DBEAFE'};
    final server = FakeOnboarding(step: 'tags', avatar: Map.of(mine));
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    // The phone remembered an older step: the server's step wins on launch.
    await store.writeUser(const StoredUser(id: 'u', onboardingStep: 'avatar'));
    final app = await pumpVibraApp(
      tester,
      server: server.call,
      store: store,
      signedInAs: const StoredUser(id: 'u', onboardingStep: 'avatar'),
      refresh: () => FakeResponse(200, authSession(const StoredUser(id: 'u', onboardingStep: 'tags'))),
    );
    expect(find.byType(TagsStepScreen), findsOneWidget);
    expect(find.text('3/4'), findsOneWidget);
    // Back to S03: the saved avatar, not a new one.
    app.container.read(routerProvider).go('/onboarding/avatar');
    await settle(tester);
    expect(shownAvatar(tester).toJson(), mine);
    // Skipping ahead is not possible.
    app.container.read(routerProvider).go('/onboarding/vibe');
    await settle(tester);
    expect(find.byType(TagsStepScreen), findsOneWidget);
  });

  testWidgets('Continue is disabled until the admin minimum, and there is no Skip', (tester) async {
    final server = FakeOnboarding(step: 'tags', minTags: 2);
    await pumpVibraApp(
      tester,
      server: server.call,
      signedInAs: const StoredUser(id: 'u', onboardingStep: 'tags'),
    );
    expect(find.byKey(const Key('ob-tags-skip')), findsNothing);
    await tapKey(tester, 'ob-tag-20');
    await tapKey(tester, 'ob-tags-continue');
    expect(server.patches, isEmpty);
    await tapKey(tester, 'ob-cat-music');
    await tapKey(tester, 'ob-tag-10');
    await tapKey(tester, 'ob-tags-continue');
    expect(server.patches.single['tagIds'], [10, 20]);
  });

  testWidgets('the age gate says why and stays on details', (tester) async {
    final server = FakeOnboarding()
      ..refuse = const FakeResponse(403, {
        'code': 'UNDERAGE',
        'message': '',
        'details': {'minAge': 18},
      });
    await pumpVibraApp(
      tester,
      server: server.call,
      signedInAs: const StoredUser(id: 'u', onboardingStep: 'details'),
    );
    await tester.enterText(find.byKey(const Key('ob-name')), 'Kid');
    await tapKey(tester, 'ob-dob');
    await tapKey(tester, 'ob-dob-done');
    await settle(tester);
    await tapKey(tester, 'ob-gender-man');
    await tapKey(tester, 'ob-continue');
    expect(find.text('Sorry, Vibra is for 18+ only'), findsOneWidget);
    expect(find.byType(DetailsScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}
