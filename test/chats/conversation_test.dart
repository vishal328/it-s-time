// C-04: S13 against the fake chat server. Done when: messages typed in airplane mode send in order
// once the network is back, with no duplicates.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/chats/presentation/conversation_screen.dart';
import 'package:vibra_app/features/live/live_activities.dart';
import 'package:vibra_app/features/profile/presentation/user_profile_screen.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'chat_list_test.dart';

final chatId = uid(101);

Map<String, Object?> msg(String id, String text, {bool mine = false, String? state}) => {
  'id': id,
  'chatId': chatId,
  'senderId': mine ? testUser.id : uid(201),
  'kind': 'text',
  'text': text,
  'clientId': null,
  'createdAt': '2026-12-01T08:00:00.000Z',
  'state': mine ? (state ?? 'sent') : null,
  'media': null,
  'replyTo': null,
  'reactions': <Object?>[],
  'voice': null,
};

Future<({FakeChats server, dynamic app})> openConversation(WidgetTester tester, {FakeChats? server}) async {
  final s = server ?? FakeChats();
  final app = await pumpVibraApp(tester, server: FakeProfile().call, chats: s.call);
  await settle(tester);
  app.container.read(routerProvider).push('/chats/$chatId');
  await settle(tester);
  return (server: s, app: app);
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('composer')), text);
  await tester.pump();
  await tester.tap(find.byKey(const Key('send')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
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

  testWidgets('airplane mode: messages wait with a clock, then go in order once, with no duplicates', (tester) async {
    final r = await openConversation(tester);
    r.server.offline = true;
    for (final t in ['one', 'two', 'three']) {
      await type(tester, t);
    }
    expect(find.text('one'), findsOneWidget);
    expect(find.text('three'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('pending-')),
      findsNWidgets(3),
    );
    expect(r.server.sent, isEmpty);

    // Back online: the retry sends them, in order, once.
    r.server.offline = false;
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(r.server.sent, ['one', 'two', 'three']);
    expect(
      find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('pending-')),
      findsNothing,
    );
    expect(find.text('two'), findsOneWidget);
    await tester.pump(const Duration(seconds: 40));
    expect(r.server.sent, ['one', 'two', 'three']);
  });

  testWidgets('"Send a flame" on the iPhone streak island: the chat opens and sends one flame', (tester) async {
    final s = FakeChats();
    final app = await pumpVibraApp(tester, server: FakeProfile().call, chats: s.call);
    await settle(tester);
    app.container.read(routerProvider).push('/chats/$chatId?send=flame');
    await settle(tester);
    expect(s.sent, [liveFlame]);
    expect(find.byType(ConversationScreen), findsOneWidget);
  });

  testWidgets('an answer lost after the server stored it: the retry does not duplicate', (tester) async {
    final r = await openConversation(tester);
    r.server.loseAnswers = true;
    await type(tester, 'only once');
    await tester.pump(const Duration(milliseconds: 100));
    expect(r.server.sent, ['only once']);
    r.server.loseAnswers = false;
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(r.server.sent, ['only once']);
    expect(r.server.messages[chatId], hasLength(1));
    expect(find.text('only once'), findsOneWidget);
    await tester.pump(const Duration(seconds: 40));
  });

  testWidgets('header, "Be kind", "You both like", bubbles and ticks; tapping the name opens the profile', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {
      ...server.detailOf(chatId),
      'commonTagIds': [10, 11],
    };
    server.messages[chatId] = [
      msg('1', 'Hi Aarav!'),
      msg('2', 'Hey 👋', mine: true, state: 'read'),
      msg('3', 'Where are you from?', mine: true, state: 'delivered'),
    ];
    final r = await openConversation(tester, server: server);
    expect(find.text('Leela'), findsOneWidget);
    expect(find.text('Last seen recently'), findsOneWidget);
    expect(find.textContaining('Be kind & stay safe'), findsOneWidget);
    expect(find.textContaining('You both like: Pop, Rock'), findsOneWidget);
    expect(find.byKey(const Key('read-2')), findsOneWidget);
    expect(find.byKey(const Key('delivered-3')), findsOneWidget);
    // Opening it marks their message read.
    expect(r.server.calls, contains('POST /chats/$chatId/read'));
    await tapKey(tester, 'conversation-person');
    expect(find.byType(UserProfileScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(UserProfileScreen))).pop();
    await settle(tester);
  });

  testWidgets('live: a new message appears and is read; their read receipt turns your ticks', (tester) async {
    final server = FakeChats();
    server.messages[chatId] = [msg('5', 'mine', mine: true)];
    final r = await openConversation(tester, server: server);
    expect(find.byKey(const Key('sent-5')), findsOneWidget);
    final socket = r.app.realtime.current!;
    socket.push('message.read', {'chatId': chatId, 'userId': uid(201), 'upTo': '5'});
    await settle(tester);
    expect(find.byKey(const Key('read-5')), findsOneWidget);
    final reads = r.server.calls.where((c) => c == 'POST /chats/$chatId/read').length;
    socket.push('message.new', msg('6', 'Just landed in Goa ✈️'));
    await settle(tester);
    expect(find.text('Just landed in Goa ✈️'), findsOneWidget);
    expect(r.server.calls.where((c) => c == 'POST /chats/$chatId/read').length, reads + 1);
  });

  testWidgets('a burst of messages marks the chat read twice at most, not once per message', (tester) async {
    final server = FakeChats();
    server.messages[chatId] = [msg('5', 'mine', mine: true)];
    final r = await openConversation(tester, server: server);
    final socket = r.app.realtime.current!;
    final reads = r.server.calls.where((c) => c == 'POST /chats/$chatId/read').length;
    for (var i = 6; i < 12; i++) {
      socket.push('message.new', msg('$i', 'hey $i'));
    }
    await settle(tester);
    expect(find.text('hey 11'), findsOneWidget);
    final now = r.server.calls.where((c) => c == 'POST /chats/$chatId/read').length;
    expect(now - reads, inInclusiveRange(1, 2));
  });

  testWidgets('request sent: the note, and the composer waits for them to accept', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'status': 'request', 'canSend': false, 'waitingFor': 'REQUEST_PENDING'};
    server.messages[chatId] = [msg('1', 'Hi! Can we be friends? 😊', mine: true)];
    await openConversation(tester, server: server);
    expect(find.byKey(const Key('request-sent')), findsOneWidget);
    expect(find.text('They can reply once they accept'), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const Key('composer'))).enabled, isFalse);
  });

  testWidgets('a message the server refuses shows "Not sent", and Delete removes it', (tester) async {
    final r = await openConversation(tester);
    await type(tester, 'buy scamword');
    await settle(tester);
    expect(find.text('Not sent: some words are not allowed'), findsOneWidget);
    // The rest still goes.
    await type(tester, 'sorry, hello');
    await settle(tester);
    expect(r.server.sent, ['sorry, hello']);
    await tester.tap(find.text('Not sent: some words are not allowed'));
    await settle(tester);
    await tapKey(tester, 'failed-delete');
    expect(find.text('buy scamword'), findsNothing);
  });

  testWidgets('⋯: pin, mute 8 hours, delete chat', (tester) async {
    final r = await openConversation(tester);
    await tapKey(tester, 'conversation-more');
    await tapKey(tester, 'more-pin');
    expect(find.text('Pinned'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tapKey(tester, 'conversation-more');
    await tapKey(tester, 'more-mute');
    await tapKey(tester, 'mute-8h');
    expect(find.textContaining('Chat muted'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tapKey(tester, 'conversation-more');
    await tapKey(tester, 'more-delete');
    expect(find.byType(ConversationScreen), findsNothing);
    expect(find.text('Chat deleted'), findsOneWidget);
    expect(r.server.calls.where((c) => c == 'PATCH /chats/$chatId'), hasLength(3));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Discover "👋 Hi" opens the chat; a refusal says why', (tester) async {
    final chats = FakeChats();
    var outcome = 'active';
    final app = await pumpVibraApp(
      tester,
      server: FakeProfile().call,
      chats: (o) {
        if (o.path.endsWith('/chats') && o.method == 'POST') {
          return FakeResponse(200, {
            'outcome': outcome,
            'reason': outcome == 'refused' ? 'NOT_ACCEPTING' : null,
            'chat': outcome == 'refused'
                ? null
                : {'id': chatId, 'status': outcome, 'startedBy': testUser.id, 'expiresAt': null, 'other': chats.detailOf(chatId)['other']},
          });
        }
        return chats.call(o);
      },
      discover: (o) => o.path.endsWith('/count')
          ? const FakeResponse(200, {'count': 1})
          : FakeResponse(200, {
              'items': [
                {
                  'id': uid(201),
                  'handle': 'leela',
                  'displayName': 'Leela',
                  'verified': false,
                  'age': 24,
                  'gender': 'woman',
                  'country': null,
                  'city': null,
                  'bio': 'hi',
                  'vibe': null,
                  'avatar': jsonDecode(jsonEncode(chats.detailOf(chatId)['other']))['avatar'],
                  'online': false,
                  'commonTagCount': 0,
                  'isNew': false,
                },
              ],
              'nextCursor': null,
              'count': 1,
            }),
    );
    await settle(tester);
    await tapKey(tester, 'hi-${uid(201)}');
    expect(find.byType(ConversationScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(ConversationScreen))).pop();
    await settle(tester);
    outcome = 'refused';
    await tapKey(tester, 'hi-${uid(201)}');
    expect(find.text("They aren't accepting messages."), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(app, isNotNull);
  });
}
