// S-05: S19 with New and Earlier, grouped requests, broadcasts, Mark all read, chips, and a tap that
// opens the row's screen; the bell shows the unread count.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/chats/presentation/requests_screen.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

const _avatar = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};

Map<String, Object?> notif(
  String id,
  String type, {
  bool read = false,
  int count = 1,
  String route = '/requests',
  String? title,
  String? body,
  String? campaignId,
}) => {
  'id': id,
  'type': type,
  'category': 'activity',
  'actor': type == 'broadcast' || type == 'campaign'
      ? null
      : {'id': '00000000-0000-4000-8000-000000000409', 'displayName': 'Omar', 'avatar': _avatar},
  'count': count,
  'title': title,
  'body': body,
  'route': route,
  'campaignId': campaignId,
  'createdAt': '2026-12-01T09:00:00.000Z',
  'read': read,
};

class FakeNotifications {
  FakeNotifications(this.items);
  final List<Map<String, Object?>> items;
  final calls = <String>[];
  int get unread => items.where((n) => n['read'] != true).length;

  FakeResponse call(RequestOptions o) {
    final path = o.path.replaceFirst(RegExp('^.*/api/v1'), '');
    calls.add('${o.method} $path${o.queryParameters['category'] != null ? ' ${o.queryParameters['category']}' : ''}');
    if (path.endsWith('/unread')) return FakeResponse(200, {'unread': unread});
    if (path.endsWith('/read')) {
      final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map?;
      final ids = (body?['ids'] as List?)?.cast<String>();
      for (final n in items) {
        if (ids == null || ids.contains(n['id'])) n['read'] = true;
      }
      return FakeResponse(200, {'unread': unread});
    }
    final cat = o.queryParameters['category'];
    return FakeResponse(200, {'items': cat == null ? items : items.where((n) => n['category'] == cat).toList(), 'nextCursor': null});
  }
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

  Future<dynamic> open(WidgetTester tester, FakeNotifications server) async {
    final app = await pumpVibraApp(tester, server: FakeProfile().call, notifications: server.call);
    await settle(tester);
    return app;
  }

  testWidgets('the bell shows the unread count and opens S19 with New and Earlier', (tester) async {
    final server = FakeNotifications([
      notif('n1', 'request.received', count: 3),
      notif('n2', 'broadcast', title: 'Diwali week 🪔', body: 'Share your lights', route: '/explore/new'),
      notif('n3', 'request.accepted', read: true, route: '/chats/00000000-0000-4000-8000-000000000101'),
    ]);
    await open(tester, server);
    final bell = find.byKey(const Key('bell')).first;
    expect(find.descendant(of: bell, matching: find.text('2')), findsOneWidget);
    await tester.tap(bell);
    await settle(tester);
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('EARLIER'), findsOneWidget);
    expect(find.textContaining('and 2 others sent you message requests'), findsOneWidget);
    expect(find.textContaining('Diwali week 🪔'), findsOneWidget);
    expect(find.textContaining('accepted your message request'), findsOneWidget);
  });

  testWidgets('Mark all read; chips ask the server for one category', (tester) async {
    final server = FakeNotifications([notif('n1', 'request.received'), notif('n2', 'request.accepted')]);
    final app = await open(tester, server);
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    await tester.tap(find.byKey(const Key('mark-all-read')));
    await settle(tester);
    expect(server.calls, contains('POST /notifications/read'));
    expect(find.text('NEW'), findsNothing);
    expect(find.byKey(const Key('mark-all-read')), findsNothing);
    await tapKey(tester, 'notif-chip-likes');
    expect(server.calls, contains('GET /notifications likes'));
    expect(find.byKey(const Key('notifications-empty')), findsOneWidget);
  });

  testWidgets('a tap marks the row read and opens its screen', (tester) async {
    final server = FakeNotifications([notif('n1', 'request.received', route: '/requests')]);
    final app = await open(tester, server);
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    await tapKey(tester, 'notif-n1');
    expect(server.items.single['read'], true);
    expect(find.byType(RequestsScreen), findsOneWidget);
  });

  testWidgets('nothing yet: the empty state', (tester) async {
    final app = await open(tester, FakeNotifications([]));
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('H-04: a campaign row shows its title and text; a tap reports the open with the campaign', (tester) async {
    const cid = '00000000-0000-4000-8000-000000000777';
    final server = FakeNotifications([
      notif('c1', 'campaign', title: 'Weekend vibes', body: 'Hi Leela, share your weekend!', route: '/explore/new', campaignId: cid),
    ]);
    final app = await open(tester, server);
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    expect(find.textContaining('Weekend vibes'), findsOneWidget);
    expect(find.textContaining('share your weekend'), findsOneWidget);
    await tester.tap(find.byKey(const Key('notif-c1')));
    await settle(tester);
    final db = app.container.read(databaseProvider);
    final queued = await tester.runAsync(() => db.select(db.analyticsQueue).get());
    final opened = queued!.where((e) => e.name == 'push.opened').toList();
    expect(opened, hasLength(1));
    expect(jsonDecode(opened.single.propsJson), {'type': 'campaign', 'campaignId': cid, 'from': 'inbox'});
  });
}
