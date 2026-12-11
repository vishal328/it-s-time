// E-09: SOULMATE in S11 and S13. The letter bar and sheet show what the server says; asking a question,
// confirming and hiding are requests to the server (nothing unlocks a letter in the app); a new letter
// arrives live (soulmate.letter) with its system row.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/chats/data/soulmate.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'chat_list_test.dart';
import 'conversation_test.dart' show chatId, msg;

Future<dynamic> openChat(WidgetTester tester, FakeChats server) async {
  final app = await pumpVibraApp(tester, server: FakeProfile().call, chats: server.call);
  await settle(tester);
  app.container.read(routerProvider).push('/chats/$chatId');
  await settle(tester);
  return app;
}

/// The lit tiles of the letter band that shows under the header when a letter unlocks (an unlocked tile is filled with the gradient).
List<int> lit(WidgetTester tester) => [
  for (var i = 0; i < 8; i++)
    if (find
        .descendant(of: find.byKey(Key('soul-letter-$i')), matching: find.byType(Container))
        .evaluate()
        .any((e) => ((e.widget as Container).decoration as BoxDecoration?)?.gradient != null))
      i,
];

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

  test('a system row "soulmate:N" is the Nth letter; anything else is not', () {
    expect(soulmateUnlock('soulmate:1'), 1);
    expect(soulmateUnlock('soulmate:8'), 8);
    expect(soulmateUnlock('soulmate:9'), isNull);
    expect(soulmateUnlock('hello'), isNull);
    expect(soulmateLetter(3), 'U');
  });

  testWidgets('S11: progress under each chat, the badge when complete, and the Soulmates chip', (tester) async {
    final server = FakeChats(
      chats: [
        chatItem(1, soul: 3),
        chatItem(2, name: 'Aiko', soul: 8),
        chatItem(3, name: 'Omar', soul: 0),
      ],
    );
    await openChats(tester, server: server);
    expect(find.byKey(Key('soul-bar-${uid(101)}')), findsOneWidget);
    expect(find.byKey(Key('soul-bar-${uid(102)}')), findsNothing);
    expect(find.byKey(Key('soul-badge-${uid(102)}')), findsOneWidget);
    expect(find.text('SOULMATE'), findsOneWidget);

    await tapKey(tester, 'chats-soulmates');
    expect(find.text('Aiko'), findsOneWidget);
    expect(find.text('Leela'), findsNothing);
    expect(find.text('Omar'), findsNothing);
  });

  testWidgets('S11: no letters (feature off or hidden): no progress, no chip', (tester) async {
    await openChats(tester, server: FakeChats(chats: [chatItem(1)]));
    expect(find.byKey(Key('soul-bar-${uid(101)}')), findsNothing);
    expect(find.byKey(const Key('chats-soulmates')), findsNothing);
  });

  testWidgets(
    'S13: the SOULMATE word in the header shows the journey; a new letter shows the letter band for a moment, with its system row',
    (tester) async {
      final server = FakeChats();
      server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 2};
      server.messages[chatId] = [msg('1', 'hey')];
      final app = await openChat(tester, server);
      // The word sits in the header; the band of letters does not take space in every chat.
      expect(find.byKey(const Key('soul-word')), findsOneWidget);
      expect(find.byKey(const Key('soul-bar')), findsNothing);

      final socket = app.realtime.current!;
      socket.push('message.new', {...msg('2', ''), 'senderId': null, 'kind': 'system', 'text': 'soulmate:3'});
      socket.push('soulmate.letter', {'chatId': chatId, 'letters': 3, 'letter': 'U', 'key': 'three-days'});
      await tester.pump(const Duration(milliseconds: 100));
      // The band slides in with the letters you had, then the new one lights up.
      expect(find.byKey(const Key('soul-bar')), findsOneWidget);
      expect(lit(tester), [0, 1]);
      await settle(tester);
      expect(lit(tester), [0, 1, 2]);
      expect(find.textContaining('Letter "U" unlocked!'), findsOneWidget);

      // A few seconds later it tucks away again; the word stays.
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(find.byKey(const Key('soul-bar')), findsNothing);
      expect(find.byKey(const Key('soul-word')), findsOneWidget);
    },
  );

  testWidgets('S13: all 8 turn the word into the gradient pill; the finale row follows the last letter', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 8};
    server.messages[chatId] = [
      {...msg('5', ''), 'senderId': null, 'kind': 'system', 'text': 'soulmate:8'},
    ];
    await openChat(tester, server);
    // All 8: the word turns into the gradient pill with hearts.
    expect(find.byKey(const Key('soul-word-done')), findsOneWidget);
    expect(find.textContaining('Letter "E" unlocked!'), findsOneWidget);
    final letter = tester.getTopLeft(find.textContaining('Letter "E" unlocked!')).dy;
    final finale = tester.getTopLeft(find.textContaining('You are now SOULMATES!')).dy;
    expect(finale, greaterThan(letter));
  });

  testWidgets('S13: no SOULMATE word when the server sends no letters', (tester) async {
    await openChat(tester, FakeChats());
    expect(find.byKey(const Key('soul-word')), findsNothing);
    expect(find.byKey(const Key('soul-bar')), findsNothing);
  });

  testWidgets('the sheet: steps from the server, another question, ask it, hide SOULMATE', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 2};
    await openChat(tester, server);
    await tapKey(tester, 'soul-word');
    expect(find.text('SOULMATE journey'), findsOneWidget);
    expect(find.text('Both reply on separate days'), findsOneWidget);
    expect(find.text('What made you smile today?'), findsOneWidget);
    expect(find.byKey(const Key('soul-confirm')), findsNothing);

    await tapKey(tester, 'soul-another');
    expect(server.soulOffsets, [0, 1]);

    await tapKey(tester, 'soul-ask');
    expect(server.sent, ['What made you smile today?']);
    expect(find.text('SOULMATE journey'), findsNothing);

    await tapKey(tester, 'soul-word');
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': null};
    await tester.ensureVisible(find.byKey(const Key('soul-hide')));
    await tapKey(tester, 'soul-hide');
    expect(server.calls, contains('PUT /me/soulmate'));
    expect(find.byKey(const Key('soul-word')), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the sheet: Confirm only when the server offers it; then it waits for them', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 6};
    server.soul[chatId] = FakeChats.soulState(chatId, letters: 6, canConfirm: true);
    await openChat(tester, server);
    await tapKey(tester, 'soul-word');
    await tester.ensureVisible(find.byKey(const Key('soul-confirm')));
    await tapKey(tester, 'soul-confirm');
    expect(server.calls, contains('POST /chats/$chatId/soulmate/confirm'));
    expect(find.byKey(const Key('soul-confirm')), findsNothing);
    expect(find.text('You confirmed. Waiting for them.'), findsOneWidget);
  });

  testWidgets('the first chat with SOULMATE on explains the word once; the cross closes it; not again', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 1};
    final app = await openChat(tester, server);
    expect(find.byKey(const Key('soul-tip')), findsOneWidget);
    expect(find.text('Unlock SOULMATE together, one letter at a time. Tap to see how.'), findsOneWidget);
    // Its arrow sits under the word.
    final word = tester.getRect(find.byKey(const Key('soul-word')));
    final tip = tester.getRect(find.byKey(const Key('soul-tip')));
    expect(tip.top, closeTo(word.bottom, 6));
    expect(tip.right, closeTo(word.center.dx + 28, 1));

    await tapKey(tester, 'soul-tip-close');
    expect(find.byKey(const Key('soul-tip')), findsNothing);

    app.container.read(routerProvider).pop();
    await settle(tester);
    app.container.read(routerProvider).push('/chats/$chatId');
    await settle(tester);
    expect(find.byKey(const Key('soul-word')), findsOneWidget);
    expect(find.byKey(const Key('soul-tip')), findsNothing);
  });

  testWidgets('tapping the tip opens the journey; it closes by itself after a while', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 1};
    await openChat(tester, server);
    await tester.tap(find.byKey(const Key('soul-tip')));
    await settle(tester);
    expect(find.text('SOULMATE journey'), findsOneWidget);
    expect(find.byKey(const Key('soul-tip')), findsNothing);
  });

  testWidgets('the tip closes by itself after 10 seconds', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 1};
    await openChat(tester, server);
    expect(find.byKey(const Key('soul-tip')), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await settle(tester);
    expect(find.byKey(const Key('soul-tip')), findsNothing);
  });

  testWidgets('no tip when SOULMATE is off for the chat', (tester) async {
    await openChat(tester, FakeChats());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('soul-tip')), findsNothing);
  });

  testWidgets('a narrow phone with a long name: the word shrinks to hearts and 3/8, the name keeps its room', (tester) async {
    final view = tester.view;
    view.physicalSize = const Size(1080, 2400); // 360 x 800
    final server = FakeChats();
    final base = server.detailOf(chatId);
    server.details[chatId] = {
      ...base,
      'soulmateLetters': 3,
      'other': {...(base['other']! as Map<String, Object?>), 'displayName': 'Alexandrina Montgomery'},
    };
    await openChat(tester, server);
    expect(find.byKey(const Key('soul-word-count')), findsOneWidget);
    expect(find.text('3/8'), findsOneWidget);
    expect(find.byKey(const Key('soul-word-0')), findsNothing);
  });

  testWidgets('room for both: the whole word', (tester) async {
    // The test font draws every letter as a wide square, so "room" here is a wider screen.
    tester.view.physicalSize = const Size(1620, 2532); // 540 wide
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 3};
    await openChat(tester, server);
    expect(find.byKey(const Key('soul-word-0')), findsOneWidget);
    expect(find.byKey(const Key('soul-word-count')), findsNothing);
  });
}
