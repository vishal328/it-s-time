// Home keeps its tabs fresh without a manual pull (live_sync.dart): a tab shown again refreshes what
// may have changed (at most once per LiveSync.minGap, never right after Home loaded it), coming back to
// the front refreshes your profile and chats, a foreground push refreshes what it is about, and your
// own changes (avatar, posts) update the profile.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/push/push_backend.dart';
import 'package:vibra_app/core/realtime/realtime_manager.dart';
import 'package:vibra_app/core/ui/vibra_tab_bar.dart';
import 'package:vibra_app/features/home/live_sync.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibra_app/core/api/generated/vibra_api.dart' show GetNotificationsCategory;
import 'package:vibra_app/features/notifications/notifications_controller.dart';
import 'package:vibra_app/features/profile/data/me_controller.dart';

import 'package:vibra_app/features/explore/data/posts_controller.dart';

import '../chats/conversation_test.dart' show chatId, openConversation;
import '../core/push_service_test.dart' show FakePushBackend;
import '../explore/explore_test.dart' show FakePosts, postJson;
import '../discover/discover_test.dart' show FakeDiscover;
import '../fake_realtime.dart';
import '../helpers.dart';
import '../notifications/notifications_test.dart' show FakeNotifications, notif;
import '../profile/profile_test.dart' show FakeProfile, tapKey;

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

  Future<void> tab(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(VibraTabBar), matching: find.bySemanticsLabel(label)));
    await settle(tester);
  }

  int count(List<RequestOptions> requests, String method, RegExp path) =>
      requests.where((o) => o.method == method && path.hasMatch(o.path)).length;

  final me = RegExp(r'(^|/)me$');
  final chats = RegExp(r'(^|/)chats$');
  final feed = RegExp(r'/feed/for-you$');

  testWidgets('a tab shown again refreshes its data, once per gap and not right after Home loaded it', (tester) async {
    final profile = FakeProfile();
    final app = await pumpVibraApp(tester, server: profile.call);
    var now = DateTime.now();
    app.container.read(liveSyncProvider).clock = () => now;
    final r = app.adapter.requests;

    // Home just loaded every tab: opening them now adds no request.
    final meAtStart = count(r, 'GET', me), chatsAtStart = count(r, 'GET', chats), feedAtStart = count(r, 'GET', feed);
    await tab(tester, 'Profile');
    await tab(tester, 'Chat');
    await tab(tester, 'Explore');
    expect(count(r, 'GET', me), meAtStart);
    expect(count(r, 'GET', chats), chatsAtStart);
    expect(count(r, 'GET', feed), feedAtStart);

    // Later, each tab shown refreshes what it shows...
    now = now.add(const Duration(minutes: 1));
    await tab(tester, 'Profile');
    expect(count(r, 'GET', me), meAtStart + 1);
    await tab(tester, 'Chat');
    expect(count(r, 'GET', chats), chatsAtStart + 1);
    await tab(tester, 'Explore');
    expect(count(r, 'GET', feed), feedAtStart + 1);

    // ...but switching back and forth soon after does not call again.
    await tab(tester, 'Profile');
    await tab(tester, 'Chat');
    expect(count(r, 'GET', me), meAtStart + 1);
    expect(count(r, 'GET', chats), chatsAtStart + 1);
  });

  testWidgets('back in front: your profile and chats refresh', (tester) async {
    final profile = FakeProfile();
    final app = await pumpVibraApp(tester, server: profile.call);
    var now = DateTime.now();
    app.container.read(liveSyncProvider).clock = () => now;
    final r = app.adapter.requests;
    final meBefore = count(r, 'GET', me), chatsBefore = count(r, 'GET', chats);

    now = now.add(const Duration(minutes: 5));
    final fg = app.container.read(appForegroundProvider.notifier);
    fg.value = false;
    await settle(tester);
    fg.value = true;
    await settle(tester);
    expect(count(r, 'GET', me), meBefore + 1);
    expect(count(r, 'GET', chats), chatsBefore + 1);
  });

  testWidgets('a follow push in the foreground updates the bell and your counters at once', (tester) async {
    final profile = FakeProfile();
    final push = FakePushBackend();
    final app = await pumpVibraApp(tester, server: profile.call, pushBackend: push);
    final r = app.adapter.requests;
    final meBefore = count(r, 'GET', me), unreadBefore = count(r, 'GET', RegExp(r'/notifications/unread$'));

    // Someone followed you: the server's counters change.
    profile.me = {
      ...profile.me,
      'counters': {'followers': 13, 'following': 3, 'posts': 0, 'visitors': 7},
    };
    push.foregroundCtl.add(const PushMessage(title: 'Leela followed you', data: {'type': 'social.follow', 'route': '/profile'}));
    await settle(tester);
    expect(count(r, 'GET', me), meBefore + 1);
    expect(count(r, 'GET', RegExp(r'/notifications/unread$')), unreadBefore + 1);

    await tab(tester, 'Profile');
    expect(find.text('13'), findsWidgets);
  });

  testWidgets('"N active now" follows people in the list coming online and going offline, with no request', (tester) async {
    final discover = FakeDiscover(people: 8); // People 0-4 are online.
    final realtime = FakeRealtimeTransport()..online.addAll([for (final x in discover.all.take(5)) x['id']! as String]);
    final app = await pumpVibraApp(tester, server: FakeProfile().call, discover: discover.call, realtime: realtime);
    expect(find.text('5 active now'), findsOneWidget);
    final calls = discover.calls.length;

    final presence = app.container.read(presenceProvider.notifier);
    presence.apply(discover.all[0]['id']! as String, false);
    presence.apply(discover.all[6]['id']! as String, true);
    presence.apply(discover.all[7]['id']! as String, true);
    await settle(tester);
    expect(find.text('6 active now'), findsOneWidget);

    presence.apply(discover.all[6]['id']! as String, false);
    await settle(tester);
    expect(find.text('5 active now'), findsOneWidget);
    expect(discover.calls.length, calls);
  });

  testWidgets('marking a notification read shows it read under every chip already loaded', (tester) async {
    final server = FakeNotifications([notif('n1', 'comment'), notif('n2', 'comment')]);
    final app = await pumpVibraApp(tester, server: FakeProfile().call, notifications: server.call);
    final c = app.container;
    final all = c.listen(notificationsProvider(null), (_, _) {});
    final activity = c.listen(notificationsProvider(GetNotificationsCategory.activity), (_, _) {});
    await settle(tester);

    unawaited(c.read(notificationsProvider(GetNotificationsCategory.activity).notifier).markRead(['n1']));
    await settle(tester);
    bool read(ProviderSubscription<AsyncValue<NotificationsState>> sub, String id) =>
        sub.read().value!.items.firstWhere((n) => n.id == id).read;
    expect(read(all, 'n1'), true);
    expect(read(activity, 'n1'), true);
    expect(read(all, 'n2'), false);
    expect(c.read(unreadNotificationsProvider).value, 1);
    all.close();
    activity.close();
  });

  testWidgets('Discover reloads once the server has your new tags', (tester) async {
    final discover = FakeDiscover(people: 3);
    final profile = FakeProfile();
    final app = await pumpVibraApp(tester, server: profile.call, discover: discover.call);
    final pages = discover.calls.where((x) => x.startsWith('page')).length;

    unawaited(app.container.read(meProvider.notifier).setTags([1, 10, 22]));
    await settle(tester);
    expect(discover.calls.where((x) => x.startsWith('page')).length, pages + 1);
  });

  testWidgets('pinning from inside a chat updates the chat list; back in front, the open chat catches up', (tester) async {
    final r = await openConversation(tester);
    int lists() => r.server.calls.where((c) => c == 'GET /chats').length;
    int pages() => r.server.calls.where((c) => c.startsWith('GET /chats/$chatId/messages')).length;
    final listsBefore = lists();
    await tapKey(tester, 'conversation-more');
    await tapKey(tester, 'more-pin');
    expect(lists(), listsBefore + 1);
    await tester.pump(const Duration(seconds: 2));

    final pagesBefore = pages();
    final fg = (r.app.container as ProviderContainer).read(appForegroundProvider.notifier);
    fg.value = false;
    await settle(tester);
    fg.value = true;
    await settle(tester);
    expect(pages(), greaterThan(pagesBefore));
  });

  testWidgets('a post you delete leaves an open hashtag page too', (tester) async {
    final posts = FakePosts();
    final mine = postJson('m1', text: 'Mine #run', mine: true, hashtags: ['run']);
    posts.mine.add(mine);
    posts.tagged['run'] = [mine];
    final app = await pumpVibraApp(tester, server: FakeProfile().call, posts: posts.call);
    final c = app.container;
    final sub = c.listen(postListProvider(const HashtagSource('run')), (_, _) {});
    await settle(tester);
    expect(sub.read().value!.items, hasLength(1));

    unawaited(c.read(postActionsProvider).delete('m1'));
    await settle(tester);
    expect(sub.read().value!.items, isEmpty);
    sub.close();
  });
}
