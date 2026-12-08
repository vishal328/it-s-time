// AN-02: the home-screen widgets get a snapshot of today's picks and the chats whenever they change:
// up to five picks that open their profiles, three chats with unread ones first and their streaks
// (names and counts, never message text), the words in the person's language, and the avatars.
// Nothing changed: nothing sent. Signing out empties the widgets.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/home/home_shell.dart';
import 'package:vibra_app/features/live/home_widgets.dart';
import 'package:vibra_app/features/live/live_activities.dart';

import '../chats/chat_list_test.dart' show FakeChats, chatItem, uid;
import '../discover/discover_test.dart' show FakeDiscover;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile;

class FakeWidgetsHost implements HomeWidgetsHost {
  final updates = <Map<String, Object?>>[];
  int clears = 0;

  @override
  Future<void> update(Map<String, Object?> snapshot) async => updates.add(snapshot);

  @override
  Future<void> clear() async => clears++;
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

  Future<(FakeWidgetsHost, ProviderContainer, FakeChats)> open(WidgetTester tester, {int picks = 7}) async {
    final host = FakeWidgetsHost();
    final discover = FakeDiscover(people: 10);
    discover.picks = discover.all.take(picks).toList();
    final chats = FakeChats(
      chats: [
        chatItem(1, name: 'Asha', text: 'secret plans', streak: {'days': 6, 'atRisk': true, 'endsAt': null}),
        chatItem(2, name: 'Omar', unread: 3),
        chatItem(3, name: 'Zoya'),
        chatItem(4, name: 'Mia', unread: 1),
      ],
    );
    final app = await pumpVibraApp(
      tester,
      server: FakeProfile().call,
      discover: discover.call,
      chats: chats.call,
      overrides: [homeWidgetsHostProvider.overrideWithValue(host), liveAvatarProvider.overrideWithValue((_) async => null)],
    );
    await settle(tester);
    return (host, app.container, chats);
  }

  testWidgets('picks and chats go to the widgets: five picks, unread chats first, no message text', (tester) async {
    final (host, _, _) = await open(tester);
    expect(host.updates, isNotEmpty);
    final s = host.updates.last;
    final picks = (s['picks']! as List).cast<Map<String, Object?>>();
    expect(picks, hasLength(5));
    expect(picks.first['name'], 'Person 0');
    expect(picks.first['route'], '/users/${picks.first['id']}?via=widget');
    final chats = (s['chats']! as List).cast<Map<String, Object?>>();
    expect(chats.map((c) => c['name']), ['Omar', 'Mia', 'Asha']); // unread first, then the list's order
    expect(chats.first['unread'], 3);
    expect(chats.last['streak'], 6);
    expect(chats.last['route'], '/chats/${uid(101)}');
    expect(s['unreadChats'], 2);
    expect('$s', isNot(contains('secret plans')));
    final strings = (s['strings']! as Map).cast<String, Object?>();
    expect(strings['picksTitle'], "Today's picks");
    expect(strings['chatsTitle'], 'Chats');
    expect(strings['unread'], '2 unread');
    expect(strings['chatsEmpty'], "You're all caught up");
    // AN-04: the app shortcuts: Vibe Match, New post, the two most recent chats with their faces.
    final shortcuts = (s['shortcuts']! as List).cast<Map<String, Object?>>();
    expect(shortcuts.map((x) => x['label']), ['Vibe Match', 'New post', 'Asha', 'Omar']);
    expect(shortcuts.map((x) => x['route']), ['/match/vibe', '/explore/new', '/chats/${uid(101)}', '/chats/${uid(102)}']);
    expect(shortcuts[2]['person'], uid(201));
  });

  testWidgets('the same data again sends nothing; signing out clears the widgets', (tester) async {
    final (host, c, _) = await open(tester);
    final sent = host.updates.length;
    await c.read(homeWidgetsProvider(true)).push(chatOn: true);
    expect(host.updates, hasLength(sent));

    unawaited(c.read(sessionProvider.notifier).signOut());
    await settle(tester);
    expect(host.clears, 1);
  });

  testWidgets('no picks today: the widget shows its empty text', (tester) async {
    final (host, _, _) = await open(tester, picks: 0);
    final s = host.updates.last;
    expect(s['picks'], isEmpty);
    expect((s['strings']! as Map)['picksEmpty'], 'New people are waiting. Open Vibra.');
  });

  testWidgets('vibra://app/chats (the Chats widget, app shortcuts) opens Home on the Chat tab', (tester) async {
    final (_, c, _) = await open(tester);
    expect(c.read(homeTabProvider), 0);
    c.read(routerProvider).go('/chats');
    await settle(tester);
    expect(c.read(homeTabProvider), 2); // Discover, Explore, Chat, Profile
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('Omar'), findsWidgets);
  });
}
