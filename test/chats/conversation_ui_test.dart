// S13 polish. Done when: the SOULMATE word stays in the header while reading back through older
// messages; "Jump to latest" shows far up and brings you back; each day has its chip;
// the composer's one button is the mic when empty and Send once there is text.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'chat_list_test.dart';
import 'conversation_test.dart' show chatId, msg;
import 'soulmate_test.dart' show openChat;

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

  double jumpOpacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(find.ancestor(of: find.byKey(const Key('jump-latest')), matching: find.byType(AnimatedOpacity)).first)
      .opacity;

  testWidgets('the SOULMATE word stays in the header while reading back; Jump to latest', (tester) async {
    final server = FakeChats();
    server.details[chatId] = {...server.detailOf(chatId), 'soulmateLetters': 3};
    server.messages[chatId] = [for (var i = 0; i < 40; i++) msg('$i', 'message number $i', mine: i.isEven)];
    await openChat(tester, server);
    expect(find.byKey(const Key('soul-word')), findsOneWidget);
    expect(jumpOpacity(tester), 0);

    // Drag the list down (towards older messages).
    await tester.drag(find.byKey(const Key('conversation-list')), const Offset(0, 700));
    await settle(tester);
    expect(find.byKey(const Key('soul-word')), findsOneWidget);
    expect(jumpOpacity(tester), 1);

    await tester.tap(find.byKey(const Key('jump-latest')));
    await settle(tester);
    expect(find.byKey(const Key('soul-word')), findsOneWidget);
    expect(jumpOpacity(tester), 0);
  });

  testWidgets('a day chip above each day; the composer button turns from mic to Send', (tester) async {
    final server = FakeChats();
    server.messages[chatId] = [msg('1', 'hello there')];
    await openChat(tester, server);
    expect(
      find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('day-')),
      findsOneWidget,
    );

    expect(find.byKey(const Key('record')), findsOneWidget);
    expect(find.byKey(const Key('send')), findsNothing);
    await tester.enterText(find.byKey(const Key('composer')), 'hi');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('send')), findsOneWidget);
    expect(find.byKey(const Key('record')), findsNothing);
  });
}
