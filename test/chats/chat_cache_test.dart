// A chat opens from the local database: the header and messages show at once and the server only
// refreshes them. A chat never opened on this phone shows the person from the chat list and the loader,
// never an empty chat.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/ui/vibra_loader.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile;
import 'chat_list_test.dart';
import 'conversation_test.dart' show chatId, msg;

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

  bool isChatCall(String path) => RegExp('/chats/$chatId(/messages)?\$').hasMatch(path);

  testWidgets('first open: the person from the chat list and the loader; both requests at once', (tester) async {
    final server = FakeChats(chats: [chatItem(1, name: 'Leela from list')]);
    server.messages[chatId] = [msg('1', 'Hi there')];
    var gate = Completer<void>();
    final app = await pumpVibraApp(
      tester,
      server: FakeProfile().call,
      chats: server.call,
      hold: (o) => o.method == 'GET' && isChatCall(o.path) ? gate.future : null,
    );
    await settle(tester);
    app.container.read(routerProvider).push('/chats/$chatId');
    await settle(tester);

    expect(find.text('Leela from list'), findsOneWidget);
    expect(find.byType(VibraLoader), findsWidgets);
    expect(find.textContaining('Be kind'), findsNothing);
    // The header and the messages were asked for together, not one after the other.
    expect(app.adapter.requests.where((r) => r.method == 'GET' && isChatCall(r.path)), hasLength(2));

    gate.complete();
    gate = Completer<void>()..complete();
    await settle(tester);
    expect(find.text('Leela'), findsOneWidget);
    expect(find.text('Hi there'), findsOneWidget);
    expect(find.textContaining('Be kind'), findsOneWidget);
  });

  testWidgets('reopening shows the saved header and messages before the server answers', (tester) async {
    final server = FakeChats();
    server.messages[chatId] = [msg('1', 'Saved hello')];
    Completer<void>? gate;
    final app = await pumpVibraApp(
      tester,
      server: FakeProfile().call,
      chats: server.call,
      hold: (o) => o.method == 'GET' && isChatCall(o.path) ? gate?.future : null,
    );
    await settle(tester);
    final router = app.container.read(routerProvider);
    router.push('/chats/$chatId');
    await settle(tester);
    expect(find.text('Saved hello'), findsOneWidget);
    expect(await app.db.readChatDetail(testUser.id, chatId), isNotNull);

    router.pop();
    await settle(tester);
    // A slow network now: the chat still opens complete, from the phone.
    gate = Completer<void>();
    router.push('/chats/$chatId');
    await settle(tester);
    expect(find.text('Leela'), findsOneWidget);
    expect(find.text('Saved hello'), findsOneWidget);
    expect(find.textContaining('Be kind'), findsOneWidget);
    gate.complete();
    await settle(tester);
  });

  testWidgets('Clear cache removes saved chat details', (tester) async {
    final server = FakeChats();
    final app = await pumpVibraApp(tester, server: FakeProfile().call, chats: server.call);
    await settle(tester);
    app.container.read(routerProvider).push('/chats/$chatId');
    await settle(tester);
    expect(await app.db.readChatDetail(testUser.id, chatId), isNotNull);
    await app.db.clearCaches();
    expect(await app.db.readChatDetail(testUser.id, chatId), isNull);
  });
}
