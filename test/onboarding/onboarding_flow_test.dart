// A-04: S02–S05 and the notifications step against a fake server that keeps the onboarding state.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/ui/vibra_button.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:vibra_app/features/avatar/vibra_avatar.dart';
import 'package:vibra_app/features/home/home_shell.dart';
import 'package:vibra_app/features/onboarding/presentation/avatar_screen.dart';
import 'package:vibra_app/features/discover/data/discover_controller.dart';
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
  Map<String, Object?> details = {'displayName': null, 'dateOfBirth': null, 'gender': null, 'handle': null, 'showMe': null};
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
      {
        'key': 'long',
        'name': 'Long',
        'emoji': '📚',
        'isPrivate': false,
        'maxPerUser': 10,
        'inOnboarding': true,
        'onboardingOrder': 30,
        'tags': [
          for (var i = 101; i <= 112; i++) {'id': i, 'key': 'l$i', 'label': 'Long $i'},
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
          details = {
            'displayName': b['displayName'],
            'dateOfBirth': b['dateOfBirth'],
            'gender': b['gender'],
            'handle': 'aarav204',
            'showMe': b['showMe'],
          };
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
    // One bar in the top row, a quarter full on step 1.
    expect(tester.widget<FractionallySizedBox>(find.byKey(const Key('ob-progress'))).widthFactor, closeTo(.25, .001));
    expect(find.text('Select your date of birth'), findsOneWidget);
    // Continue stays off, and the line above it says what is missing, one thing at a time.
    expect(find.text('Please enter a display name'), findsOneWidget);
    await tapKey(tester, 'ob-continue');
    expect(server.patches, isEmpty);
    await tester.enterText(find.byKey(const Key('ob-name')), 'Aarav');
    await settle(tester);
    expect(find.text('Please add your date of birth'), findsOneWidget);
    // Done on the keyboard opens the birthday wheel.
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await settle(tester);
    await tapKey(tester, 'ob-dob-done');
    await settle(tester);
    expect(find.text('Please pick a gender identity'), findsOneWidget);
    // Every gender: trans woman and trans man too.
    expect(find.byKey(const Key('ob-gender-trans_man')), findsOneWidget);
    await tapKey(tester, 'ob-gender-trans_woman');
    expect(find.text("Please pick who you're interested in"), findsOneWidget);
    // "Interested in": every gender admin offers, several at once (or Everyone).
    for (final g in ['woman', 'man', 'trans-woman', 'trans-man', 'non-binary']) {
      expect(find.byKey(Key('ob-showme-$g')), findsOneWidget);
    }
    await tapKey(tester, 'ob-showme-man');
    await tapKey(tester, 'ob-showme-non-binary');
    expect(find.byKey(const Key('ob-details-need')), findsNothing);
    await tapKey(tester, 'ob-continue');
    final details = server.patches.single;
    expect(details['displayName'], 'Aarav');
    expect(details['gender'], 'trans_woman');
    // "Interested in" is saved and becomes Discover's "Show me".
    expect(details['showMe'], ['man', 'non-binary']);
    expect((await app.container.read(discoverFiltersProvider.future)).genders, ['man', 'non-binary']);
    expect(details['dateOfBirth'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(app.container.read(sessionProvider).user!.onboardingStep, 'avatar');

    // S03 · avatar: rolled once, with the name under it and a row of others; picking one swaps it
    // into the row; Shuffle deals a new row; Back and forward keep the pick. One button, no Skip.
    expect(find.byType(AvatarStepScreen), findsOneWidget);
    expect(find.text('2/4'), findsOneWidget);
    expect(find.text('Aarav'), findsOneWidget);
    expect(find.text('This is how people will see you'), findsOneWidget);
    expect(find.byKey(const Key('ob-avatar-skip')), findsNothing);
    final first = shownAvatar(tester);
    AvatarConfig option(int i) => tester
        .widget<VibraAvatar>(find.descendant(of: find.byKey(Key('ob-option-$i')), matching: find.byType(VibraAvatar)))
        .config;
    final offered = option(1);
    expect(offered.key, isNot(first.key));
    await tapKey(tester, 'ob-option-1');
    final rolled = shownAvatar(tester);
    expect(rolled.key, offered.key);
    expect(option(1).key, first.key);
    await tapKey(tester, 'ob-shuffle');
    expect(shownAvatar(tester).key, rolled.key);
    app.container.read(routerProvider).go('/onboarding/details');
    await settle(tester);
    app.container.read(routerProvider).go('/onboarding/avatar');
    await settle(tester);
    expect(shownAvatar(tester).key, rolled.key);
    await tapKey(tester, 'ob-avatar-ok');
    expect(server.patches.last, {'step': 'avatar', 'avatar': rolled.toJson()});

    // S04 · tags: onboarding categories in the admin's order, per-category limit.
    expect(find.byType(TagsStepScreen), findsOneWidget);
    // Every category is its own section, one under the other.
    expect(find.text('Intent'), findsOneWidget);
    expect(find.text('Identity'), findsNothing);
    expect(find.byKey(const Key('ob-cat-music')), findsOneWidget);
    expect(find.text('Continue · 0 tags'), findsOneWidget);
    await tapKey(tester, 'ob-tag-20');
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
    expect(find.text('Optional. Shown on your profile for 24 hours.'), findsOneWidget);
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
    const mine = {
      'body': 'tall',
      'color': '#F87171',
      'eyes': 'wink',
      'mouth': 'o',
      'top': 'sprout',
      'extra': 'glasses',
      'bg': '#DBEAFE',
    };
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
    expect(find.text('Pick 2 more'), findsOneWidget);
    await tapKey(tester, 'ob-tag-20');
    expect(find.text('Pick 1 more'), findsOneWidget);
    await tapKey(tester, 'ob-tags-continue');
    expect(server.patches, isEmpty);
    await tapKey(tester, 'ob-tag-10');
    await tapKey(tester, 'ob-tags-continue');
    expect(server.patches.single['tagIds'], [10, 20]);
  });

  testWidgets('the age gate says why and stays on details', (tester) async {
    // A phone-sized screen (the details step scrolls on the small default one).
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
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
    // Done on the keyboard opens the birthday wheel.
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await settle(tester);
    await tapKey(tester, 'ob-dob-done');
    await settle(tester);
    await tapKey(tester, 'ob-gender-man');
    await tapKey(tester, 'ob-showme-everyone');
    await tapKey(tester, 'ob-continue');
    expect(find.text('Sorry, Vibra is for 18+ only'), findsOneWidget);
    expect(find.byType(DetailsScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the birthday wheel warns under 18 and keeps Done off until the date is old enough', (tester) async {
    final server = FakeOnboarding();
    await pumpVibraApp(
      tester,
      server: server.call,
      signedInAs: const StoredUser(id: 'u', onboardingStep: 'details'),
    );
    await tapKey(tester, 'ob-dob');
    // It opens on someone aged 20; roll the year forward until they are under 18.
    final year = '${DateTime.now().year - 20}';
    await tester.drag(find.text(year).last, const Offset(0, -120));
    await settle(tester);
    expect(find.text('Sorry, Vibra is for 18+ only'), findsOneWidget);
    expect(tester.widget<VibraButton>(find.byKey(const Key('ob-dob-done'))).onPressed, isNull);
  });

  testWidgets('Back on the first step asks before signing out; Keep going stays', (tester) async {
    final server = FakeOnboarding();
    final app = await pumpVibraApp(
      tester,
      server: server.call,
      signedInAs: const StoredUser(id: 'u', onboardingStep: 'details'),
    );
    await tester.tap(find.byKey(const Key('ob-back')));
    await settle(tester);
    expect(find.text('Leave setup?'), findsOneWidget);
    await tapKey(tester, 'ob-leave-stay');
    expect(find.text('Leave setup?'), findsNothing);
    expect(find.byType(DetailsScreen), findsOneWidget);
    expect(app.container.read(sessionProvider).user, isNotNull);

    await tester.tap(find.byKey(const Key('ob-back')));
    await settle(tester);
    await tapKey(tester, 'ob-leave-confirm');
    expect(app.container.read(sessionProvider).user, isNull);
  });

  testWidgets('a long category shows its first tags and "Show all"; a picked tag stays in view when closed', (tester) async {
    final server = FakeOnboarding(step: 'tags');
    await pumpVibraApp(
      tester,
      server: server.call,
      signedInAs: const StoredUser(id: 'u', onboardingStep: 'tags'),
    );
    expect(find.byKey(const Key('ob-more-long')), findsOneWidget);
    expect(find.text('Show all 12'), findsOneWidget);
    expect(find.byKey(const Key('ob-tag-109')), findsNothing);
    await tapKey(tester, 'ob-more-long');
    await tapKey(tester, 'ob-tag-109');
    await tapKey(tester, 'ob-more-long');
    expect(find.text('Show all 12'), findsOneWidget);
    expect(find.byKey(const Key('ob-tag-109')), findsOneWidget);
    expect(find.byKey(const Key('ob-tag-110')), findsNothing);
  });

  testWidgets('your picks show above the button wherever you scroll; tapping one takes it off', (tester) async {
    final server = FakeOnboarding(step: 'tags');
    await pumpVibraApp(
      tester,
      server: server.call,
      signedInAs: const StoredUser(id: 'u', onboardingStep: 'tags'),
    );
    expect(find.byKey(const Key('ob-picked')), findsNothing);
    await tapKey(tester, 'ob-tag-20');
    await tapKey(tester, 'ob-tag-101');
    expect(find.byKey(const Key('ob-picked-20')), findsOneWidget);
    expect(find.byKey(const Key('ob-picked-101')), findsOneWidget);
    // Newest first.
    expect(
      tester.getTopLeft(find.byKey(const Key('ob-picked-101'))).dx,
      lessThan(tester.getTopLeft(find.byKey(const Key('ob-picked-20'))).dx),
    );
    await tester.tap(find.byKey(const Key('ob-picked-20')));
    await settle(tester);
    expect(find.byKey(const Key('ob-picked-20')), findsNothing);
    expect(find.text('Continue · 1 tags'), findsOneWidget);
  });
}
