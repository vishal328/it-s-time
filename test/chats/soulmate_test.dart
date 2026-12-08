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

/// The lit tiles of the letter bar under the header (an unlocked tile is filled with the gradient).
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

  testWidgets('S13: the letter bar under the header shows the letters; a new one arrives live with its system row', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 2};
    server.messages[chatId] = [msg('1', 'hey')];
    final app = await openChat(tester, server);
    expect(find.byKey(const Key('soul-bar')), findsOneWidget);
    expect(lit(tester), [0, 1]);

    final socket = app.realtime.current!;
    socket.push('message.new', {...msg('2', ''), 'senderId': null, 'kind': 'system', 'text': 'soulmate:3'});
    socket.push('soulmate.letter', {'chatId': chatId, 'letters': 3, 'letter': 'U', 'key': 'three-days'});
    await settle(tester);
    expect(lit(tester), [0, 1, 2]);
    expect(find.textContaining('Letter "U" unlocked!'), findsOneWidget);
  });

  testWidgets('S13: all 8 turn the bar into the gradient band; the finale row follows the last letter', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 8};
    server.messages[chatId] = [
      {...msg('5', ''), 'senderId': null, 'kind': 'system', 'text': 'soulmate:8'},
    ];
    await openChat(tester, server);
    // All 8: the word turns into the gradient pill.
    expect(find.byKey(const Key('soul-complete')), findsOneWidget);
    expect(find.textContaining('Letter "E" unlocked!'), findsOneWidget);
    final letter = tester.getTopLeft(find.textContaining('Letter "E" unlocked!')).dy;
    final finale = tester.getTopLeft(find.textContaining('You are now SOULMATES!')).dy;
    expect(finale, greaterThan(letter));
  });

  testWidgets('S13: no bar when the server sends no letters', (tester) async {
    await openChat(tester, FakeChats());
    expect(find.byKey(const Key('soul-bar')), findsNothing);
  });

  testWidgets('the sheet: steps from the server, another question, ask it, hide SOULMATE', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 2};
    await openChat(tester, server);
    await tapKey(tester, 'soul-bar');
    expect(find.text('SOULMATE journey'), findsOneWidget);
    expect(find.text('Both reply on separate days'), findsOneWidget);
    expect(find.text('What made you smile today?'), findsOneWidget);
    expect(find.byKey(const Key('soul-confirm')), findsNothing);

    await tapKey(tester, 'soul-another');
    expect(server.soulOffsets, [0, 1]);

    await tapKey(tester, 'soul-ask');
    expect(server.sent, ['What made you smile today?']);
    expect(find.text('SOULMATE journey'), findsNothing);

    await tapKey(tester, 'soul-bar');
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': null};
    await tester.ensureVisible(find.byKey(const Key('soul-hide')));
    await tapKey(tester, 'soul-hide');
    expect(server.calls, contains('PUT /me/soulmate'));
    expect(find.byKey(const Key('soul-bar')), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the sheet: Confirm only when the server offers it; then it waits for them', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 6};
    server.soul[chatId] = FakeChats.soulState(chatId, letters: 6, canConfirm: true);
    await openChat(tester, server);
    await tapKey(tester, 'soul-bar');
    await tester.ensureVisible(find.byKey(const Key('soul-confirm')));
    await tapKey(tester, 'soul-confirm');
    expect(server.calls, contains('POST /chats/$chatId/soulmate/confirm'));
    expect(find.byKey(const Key('soul-confirm')), findsNothing);
    expect(find.text('You confirmed. Waiting for them.'), findsOneWidget);
  });
}
