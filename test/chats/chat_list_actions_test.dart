// S11: long press on a chat (pin, mute, mark as read, delete after asking) and paging that holds up:
// a new message does not collapse a long list, Unread finds unread chats on later pages, and a failed
// page offers Try again.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/features/chats/data/chats_controller.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'chat_list_test.dart' show chatItem, uid;

/// A chat server with real cursor paging and PATCH /chats/{id} and read applied.
class PagedChats {
  PagedChats(this.chats);
  final List<Map<String, Object?>> chats;
  final patches = <String, Map<String, Object?>>{};
  final read = <String>[];
  int listCalls = 0;
  bool failPages = false;

  FakeResponse call(RequestOptions o) {
    final one = RegExp(r'/chats/([^/]+)(/read)?$').firstMatch(o.path);
    if (one != null && !o.path.endsWith('/chats')) {
      final id = one.group(1)!;
      final i = chats.indexWhere((c) => c['id'] == id);
      if (one.group(2) != null) {
        read.add(id);
        if (i >= 0) chats[i] = {...chats[i], 'unreadCount': 0};
        return const FakeResponse(200, {'unreadCount': 0});
      }
      if (o.method == 'PATCH') {
        final body = ((o.data is String ? jsonDecode(o.data as String) : o.data) as Map).cast<String, Object?>();
        patches[id] = body;
        if (body['deleted'] == true) {
          chats.removeAt(i);
        } else {
          chats[i] = {
            ...chats[i],
            if (body['pinned'] != null) 'pinned': body['pinned'],
            if (body['mute'] != null) 'mutedUntil': body['mute'] == 'off' ? null : '2099-01-01T00:00:00.000Z',
          };
        }
        return const FakeResponse(204);
      }
    }
    if (o.path.endsWith('/chats')) {
      listCalls++;
      final from = int.tryParse('${o.queryParameters['cursor'] ?? 0}') ?? 0;
      if (from > 0 && failPages) return const FakeResponse(503, {'code': 'UNAVAILABLE', 'message': 'x'});
      final limit = int.tryParse('${o.queryParameters['limit'] ?? chatPageSize}') ?? chatPageSize;
      final sorted = [...chats]..sort((a, b) => (b['pinned'] == true ? 1 : 0).compareTo(a['pinned'] == true ? 1 : 0));
      final page = sorted.skip(from).take(limit).toList();
      final next = from + limit < sorted.length ? '${from + limit}' : null;
      return FakeResponse(200, {'items': page, 'nextCursor': next});
    }
    return const FakeResponse(200, {'items': <Object?>[], 'nextCursor': null});
  }
}

Future<dynamic> openList(WidgetTester tester, PagedChats server) async {
  final app = await pumpVibraApp(tester, server: FakeProfile().call, chats: server.call);
  await settle(tester);
  await tester.tap(find.bySemanticsLabel('Chat'));
  await settle(tester);
  return app;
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

  Future<void> longPress(WidgetTester tester, int n) async {
    await tester.longPress(find.byKey(Key('chat-row-${uid(100 + n)}')));
    await settle(tester);
    expect(find.byKey(const Key('chat-actions')), findsOneWidget);
  }

  testWidgets('long press: every option, then Pin pins the chat', (tester) async {
    final server = PagedChats([chatItem(1, name: 'Leela', unread: 2), chatItem(2, name: 'Omar')]);
    await openList(tester, server);
    await longPress(tester, 1);
    for (final k in ['pin', 'mute', 'read', 'report', 'block', 'delete']) {
      expect(find.byKey(Key('chat-action-$k')), findsOneWidget, reason: k);
    }
    await tapKey(tester, 'chat-action-pin');
    expect(server.patches[uid(101)], {'pinned': true});
    expect(find.text('Pinned'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(find.byKey(const Key('chat-pinned')), findsOneWidget);
  });

  testWidgets('Mute asks for how long; Mark as read clears the badge without opening the chat', (tester) async {
    final server = PagedChats([chatItem(1, unread: 3)]);
    await openList(tester, server);
    await longPress(tester, 1);
    await tapKey(tester, 'chat-action-mute');
    await tapKey(tester, 'chat-mute-8h');
    expect(server.patches[uid(101)], {'mute': '8h'});
    // The bell-off shows on the row at once, before the list comes back.
    await tester.pump();
    expect(find.byKey(Key('chat-muted-${uid(101)}')), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);

    await longPress(tester, 1);
    // Muted now: the option turns it back on.
    expect(find.text('Unmute'), findsOneWidget);
    await tapKey(tester, 'chat-action-read');
    expect(server.read, [uid(101)]);
    expect(find.byKey(Key('chat-unread-${uid(101)}')), findsNothing);
  });

  testWidgets('Delete asks first; Cancel keeps the chat, Delete removes it at once', (tester) async {
    final server = PagedChats([chatItem(1, name: 'Leela'), chatItem(2, name: 'Omar')]);
    final app = await openList(tester, server);
    await longPress(tester, 1);
    await tapKey(tester, 'chat-action-delete');
    expect(find.text('Delete this chat?'), findsOneWidget);
    await tapKey(tester, 'chat-delete-cancel');
    expect(server.patches, isEmpty);
    expect(find.text('Leela'), findsOneWidget);

    await longPress(tester, 1);
    await tapKey(tester, 'chat-action-delete');
    await tapKey(tester, 'chat-delete-confirm');
    expect(server.patches[uid(101)], {'deleted': true});
    expect(find.text('Leela'), findsNothing);
    expect(find.text('Omar'), findsOneWidget);
    expect((await app.db.readChats(testUser.id) as List).length, 1);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a new message keeps the pages already loaded (the list does not collapse)', (tester) async {
    final server = PagedChats([for (var i = 1; i <= 45; i++) chatItem(i, name: 'Person $i')]);
    final app = await openList(tester, server);
    final list = app.container.read(chatListProvider.notifier) as ChatListController;
    // Started, then frames: widget tests run on a fake clock, so awaiting it directly would never end.
    unawaited(list.loadMore());
    await settle(tester);
    expect(app.container.read(chatListProvider).value!.items, hasLength(45));
    app.realtime.current!.push('message.new', {'chatId': uid(140), 'id': '99'});
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    final s = app.container.read(chatListProvider).value!;
    expect(s.items, hasLength(45));
    expect(s.items.map((c) => c.id).toSet(), hasLength(45));
  });

  testWidgets('Unread loads more pages on its own to find unread chats further down', (tester) async {
    final server = PagedChats([for (var i = 1; i <= 40; i++) chatItem(i, name: 'Person $i', unread: i == 38 ? 1 : 0)]);
    await openList(tester, server);
    expect(find.text('Person 38'), findsNothing);
    await tapKey(tester, 'chats-unread');
    await settle(tester);
    expect(find.text('Person 38'), findsOneWidget);
  });

  testWidgets('a failed page shows Try again, which loads it', (tester) async {
    final server = PagedChats([for (var i = 1; i <= 40; i++) chatItem(i, name: 'Person $i')])..failPages = true;
    final app = await openList(tester, server);
    unawaited((app.container.read(chatListProvider.notifier) as ChatListController).loadMore());
    await settle(tester);
    await tester.dragUntilVisible(find.byKey(const Key('chats-more-retry')), find.byKey(const Key('chat-list')), const Offset(0, -400));
    server.failPages = false;
    await tapKey(tester, 'chats-more-retry');
    await settle(tester);
    expect(app.container.read(chatListProvider).value!.items, hasLength(40));
  });
}
