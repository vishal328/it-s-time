// A new message while the app is open: a banner on any other screen (tap opens the chat), none on the
// chat list or in that chat, none for a muted chat or your own message.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/realtime/realtime_manager.dart';
import 'package:vibra_app/core/router/router.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile;
import 'chat_list_actions_test.dart' show PagedChats;
import 'chat_list_test.dart' show chatItem, uid;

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

  Future<dynamic> open(WidgetTester tester, PagedChats server) async {
    final app = await pumpVibraApp(tester, server: FakeProfile().call, chats: server.call);
    await settle(tester);
    return app;
  }

  void message(dynamic app, int n, {String kind = 'text', String? text = 'Are you coming tonight?', bool mine = false}) {
    (app.container.read(realtimeEventsProvider) as RealtimeEvents).add(
      RealtimeEvent('message.new', {
        'id': '99',
        'chatId': uid(100 + n),
        'senderId': mine ? testUser.id : uid(200 + n),
        'kind': kind,
        'text': text,
        'clientId': null,
        'createdAt': '2026-12-01T10:00:00.000Z',
        'state': null,
        'media': kind == 'image' ? {'id': 'm9', 'url': 'https://r2.test/m9.webp', 'urlExpiresAt': null} : null,
        'replyTo': null,
        'reactions': <Object?>[],
        'voice': null,
      }),
    );
  }

  Future<void> gone(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
  }

  testWidgets('on Home: their name and the message; tap opens the chat', (tester) async {
    final app = await open(tester, PagedChats([chatItem(1, name: 'Leela')]));
    message(app, 1);
    await settle(tester);
    expect(find.byKey(const Key('chat-banner')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('chat-banner')), matching: find.text('Leela')), findsOneWidget);
    expect(find.text('Are you coming tonight?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat-banner')));
    await settle(tester);
    expect(find.byKey(const Key('chat-banner')), findsNothing);
    expect((app.container.read(routerProvider) as dynamic).routerDelegate.currentConfiguration.last.matchedLocation, '/chats/${uid(101)}');
    // Inside that chat now: the message shows there, no banner.
    message(app, 1, text: 'Still there?');
    await settle(tester);
    expect(find.byKey(const Key('chat-banner')), findsNothing);
    await gone(tester);
  });

  testWidgets('a photo says Photo; it goes by itself', (tester) async {
    final app = await open(tester, PagedChats([chatItem(1)]));
    message(app, 1, kind: 'image', text: null);
    await settle(tester);
    expect(
      find.descendant(of: find.byKey(const Key('chat-banner')), matching: find.textContaining('Photo', findRichText: true)),
      findsOneWidget,
    );
    await gone(tester);
    expect(find.byKey(const Key('chat-banner')), findsNothing);
  });

  testWidgets('none on the chat list, for a muted chat or for your own message', (tester) async {
    final app = await open(
      tester,
      PagedChats([
        chatItem(1),
        {...chatItem(2, name: 'Omar'), 'mutedUntil': '2099-01-01T00:00:00.000Z'},
      ]),
    );
    message(app, 2);
    message(app, 1, mine: true);
    await settle(tester);
    expect(find.byKey(const Key('chat-banner')), findsNothing);

    await tester.tap(find.bySemanticsLabel('Chat'));
    await settle(tester);
    message(app, 1);
    await settle(tester);
    expect(find.byKey(const Key('chat-banner')), findsNothing);
    await gone(tester);
  });
}
