// E-11: typing, replies and reactions in S13. Done when: they show on the other phone within a
// second (live events), survive an app restart (Drift), and no typing goes out when nobody types.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/chats/data/conversation_controller.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'chat_list_test.dart';
import 'conversation_test.dart' show chatId, msg, type;

Future<({FakeChats server, dynamic app})> open(WidgetTester tester, FakeChats server, {dynamic db}) async {
  final app = await pumpVibraApp(tester, server: FakeProfile().call, chats: server.call, db: db);
  await settle(tester);
  app.container.read(routerProvider).push('/chats/$chatId');
  await settle(tester);
  return (server: server, app: app);
}

int typingSent(dynamic app) => (app.realtime.current!.emitted as List<(String, Object?)>).where((e) => e.$1 == 'typing').length;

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

  testWidgets('their typing shows "typing…" for 5 seconds; their message ends it', (tester) async {
    final r = await open(tester, FakeChats());
    final socket = r.app.realtime.current!;
    socket.push('typing', {'chatId': chatId, 'userId': uid(201)});
    await settle(tester);
    expect(find.text('typing…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.text('typing…'), findsNothing);
    socket.push('typing', {'chatId': chatId, 'userId': uid(201)});
    await settle(tester);
    socket.push('message.new', msg('9', 'here I am'));
    await settle(tester);
    expect(find.text('typing…'), findsNothing);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('typing goes out at most every 3 s while you type, and never when you do not', (tester) async {
    var now = DateTime.utc(2026, 12, 1, 9);
    ConversationController.clock = () => now;
    addTearDown(() => ConversationController.clock = DateTime.now);
    final r = await open(tester, FakeChats());
    await tester.pump(const Duration(seconds: 4));
    expect(typingSent(r.app), 0);
    for (final t in ['h', 'he', 'hel', 'hell', 'hello']) {
      await tester.enterText(find.byKey(const Key('composer')), t);
      await tester.pump(const Duration(milliseconds: 200));
      now = now.add(const Duration(milliseconds: 200));
    }
    expect(typingSent(r.app), 1);
    now = now.add(const Duration(seconds: 3));
    await tester.enterText(find.byKey(const Key('composer')), 'hello!');
    await tester.pump();
    expect(typingSent(r.app), 2);
  });

  testWidgets('swipe right to reply: the reply bar, the reply ID goes to the server, the quote shows', (tester) async {
    final server = FakeChats();
    server.messages[chatId] = [msg('7', 'Where are you from?')];
    final r = await open(tester, server);
    await tester.drag(find.byKey(const Key('longpress-7')), const Offset(80, 0));
    await settle(tester);
    expect(find.byKey(const Key('reply-bar')), findsOneWidget);
    expect(find.text('Replying to Leela'), findsOneWidget);
    await type(tester, 'Pune!');
    await settle(tester);
    expect(find.byKey(const Key('reply-bar')), findsNothing);
    final sent = r.server.messages[chatId]!.last;
    expect(sent['text'], 'Pune!');
    expect((sent['replyTo']! as Map)['id'], '7');
    expect(find.byKey(const Key('quote-7')), findsOneWidget);
  });

  testWidgets('long press: react; it is kept in Drift and their reaction arrives live', (tester) async {
    final db = memoryDb();
    final server = FakeChats();
    server.messages[chatId] = [msg('7', 'I passed my exam!')];
    final r = await open(tester, server, db: db);
    await tester.longPress(find.byKey(const Key('longpress-7')));
    await settle(tester);
    await tapKey(tester, 'react-❤️');
    expect(r.server.calls, contains('PUT /chats/$chatId/messages/7/reaction'));
    expect(find.byKey(const Key('reaction-❤️-7')), findsOneWidget);
    // Saved with the message for the next start.
    final cached = await db.readMessages(testUser.id, chatId);
    expect(jsonDecode(cached.first.json)['reactions'], [
      {'emoji': '❤️', 'userId': testUser.id},
    ]);
    r.app.realtime.current!.push('message.reaction', {
      'chatId': chatId,
      'messageId': '7',
      'userId': uid(201),
      'emoji': '❤️',
      'reactions': [
        {'emoji': '❤️', 'userId': testUser.id},
        {'emoji': '❤️', 'userId': uid(201)},
      ],
    });
    await settle(tester);
    expect(find.text('❤️ 2'), findsOneWidget);
  });

  testWidgets('long press: copy, and delete for me', (tester) async {
    final server = FakeChats();
    server.messages[chatId] = [msg('7', 'secret plan'), msg('8', 'keep this')];
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
      return null;
    });
    final r = await open(tester, server);
    await tester.longPress(find.byKey(const Key('longpress-7')));
    await settle(tester);
    await tapKey(tester, 'menu-copy');
    expect(clipboard, 'secret plan');
    expect(find.text('Copied'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.longPress(find.byKey(const Key('longpress-7')));
    await settle(tester);
    await tapKey(tester, 'menu-hide');
    expect(r.server.calls, contains('DELETE /chats/$chatId/messages/7'));
    expect(find.text('secret plan'), findsNothing);
    expect(find.text('keep this'), findsOneWidget);
  });
}
