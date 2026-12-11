// E-07: S18 against a fake server: the badge on S14, Viewed me (clears it), rows with source, time
// and visit count, paging, My views, and opening a profile sends where it came from.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/l10n/l10n.dart';
import 'package:vibra_app/core/l10n/time_ago.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/ui/vibra_chips.dart';
import 'package:vibra_app/features/profile/presentation/user_profile_screen.dart';
import 'package:vibra_app/features/visitors/data/visitors_controller.dart';
import 'package:vibra_app/features/visitors/presentation/visitors_screen.dart';

import '../helpers.dart';
import '../onboarding/onboarding_flow_test.dart' show FakeOnboarding;
import '../profile/profile_test.dart' show FakeProfile;
import '../profile/user_profile_test.dart' show omar, omarId;

Map<String, Object?> visit(int i, {String? via = 'discover', int count = 1, Duration ago = const Duration(hours: 6)}) => {
  'id': i == 0 ? omarId : '55555555-5555-4555-8555-${i.toString().padLeft(12, '0')}',
  'handle': 'v$i',
  'displayName': i == 0 ? 'Omar' : 'Visitor $i',
  'flag': null,
  'avatar': {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'},
  'via': via,
  'lastViewedAt': DateTime.now().toUtc().subtract(ago).toIso8601String(),
  'count': count,
};

class FakeVisitors {
  final me = {...FakeProfile().me, 'newVisitors': 3};
  final calls = <String>[];

  FakeResponse call(RequestOptions o) {
    if (isPath(o, 'config')) return FakeResponse(200, publicConfig());
    if (isPath(o, 'catalog/tags')) return FakeResponse(200, FakeOnboarding.tagCatalog());
    if (isPath(o, '/me')) return FakeResponse(200, me);
    if (o.path.contains('/users/$omarId')) {
      calls.add('profile via=${o.queryParameters['via']}');
      return FakeResponse(200, omar());
    }
    if (isPath(o, '/me/views')) {
      calls.add('views');
      return const FakeResponse(200, {'items': [], 'nextCursor': null});
    }
    if (isPath(o, '/me/visitors')) {
      final cursor = o.queryParameters['cursor'] as String?;
      calls.add('visitors${cursor == null ? '' : '?$cursor'}');
      if (cursor == null) me['newVisitors'] = 0;
      return cursor == null
          ? FakeResponse(200, {
              'items': [
                visit(0, count: 2),
                visit(1, via: 'link', ago: const Duration(days: 1, hours: 2)),
                visit(2, via: null, ago: const Duration(minutes: 5)),
                for (var i = 3; i < 30; i++) visit(i, ago: const Duration(days: 3)),
              ],
              'nextCursor': 'next',
            })
          : FakeResponse(200, {
              'items': [for (var i = 30; i < 33; i++) visit(i, ago: const Duration(days: 20))],
              'nextCursor': null,
            });
    }
    return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'x', 'details': null});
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

  testWidgets('S14 shows the new-visitor badge; Viewed me lists visits and clears it', (tester) async {
    final server = FakeVisitors();
    final app = await pumpVibraApp(tester, server: server.call);
    app.container.read(routerProvider).go(Routes.profile);
    await settle(tester);
    expect(find.byKey(const Key('visitors-badge')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('visitors-badge')), matching: find.text('+3')), findsOneWidget);

    await tester.tap(find.byKey(const Key('my-stat-2')));
    await settle(tester);
    expect(find.byType(VisitorsScreen), findsOneWidget);
    expect(find.text('Profile visitors'), findsOneWidget);
    expect(find.text('Omar'), findsOneWidget);
    expect(find.text('via Discover · 6 hours ago'), findsOneWidget);
    expect(find.text('2× visits'), findsOneWidget);
    expect(find.text('via Shared link · 1 day ago'), findsOneWidget);
    expect(find.text('5 min ago'), findsOneWidget);
    expect(server.calls, ['visitors']);

    // Paging: one more request when the list nears its end, none after the last page.
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byKey(const Key('visits-list')), const Offset(0, -2500));
      await settle(tester);
    }
    expect(server.calls, ['visitors', 'visitors?next']);
    expect(find.text('Visitor 32'), findsOneWidget);

    // Back on S14 the badge is gone.
    app.container.read(routerProvider).pop();
    await settle(tester);
    expect(find.byKey(const Key('visitors-badge')), findsNothing);
  });

  testWidgets('a visitor row opens their profile, telling the server it came from Visitors', (tester) async {
    final server = FakeVisitors();
    final app = await pumpVibraApp(tester, server: server.call);
    app.container.read(routerProvider).push(visitorsRoute(VisitsKind.viewedMe));
    await settle(tester);
    await tester.tap(find.byKey(const Key('visit-row-$omarId')));
    await settle(tester);
    expect(find.byType(UserProfileScreen), findsOneWidget);
    expect(server.calls.last, 'profile via=visitors');
  });

  testWidgets('My views: the segment switches lists and shows the empty text', (tester) async {
    final server = FakeVisitors();
    final app = await pumpVibraApp(tester, server: server.call);
    app.container.read(routerProvider).push(visitorsRoute(VisitsKind.viewedMe));
    await settle(tester);
    await tester.tap(find.descendant(of: find.byType(VibraSegment<VisitsKind>), matching: find.text('My views')));
    await settle(tester);
    expect(server.calls.last, 'views');
    expect(find.text("You haven't viewed anyone yet"), findsOneWidget);
  });

  testWidgets('a profile saved by an older app version (no newVisitors) is reloaded, not a crash', (tester) async {
    final server = FakeVisitors();
    final app = await pumpVibraApp(tester, server: server.call);
    final old = {...server.me}..remove('newVisitors');
    await app.db.writeSetting('me.${testUser.id}', jsonEncode(old));
    app.container.read(routerProvider).go(Routes.profile);
    await settle(tester);
    expect(find.byKey(const Key('visitors-badge')), findsOneWidget);
  });

  test('times read like the prototype', () {
    final l = L10n.forLocale(const Locale('en'));
    final now = DateTime.utc(2026, 12, 1, 12);
    expect(timeAgo(l, now.subtract(const Duration(seconds: 20)), now), 'Just now');
    expect(timeAgo(l, now.subtract(const Duration(minutes: 1)), now), '1 min ago');
    expect(timeAgo(l, now.subtract(const Duration(hours: 1)), now), '1 hour ago');
    expect(timeAgo(l, now.subtract(const Duration(hours: 15)), now), '15 hours ago');
    expect(timeAgo(l, now.subtract(const Duration(hours: 30)), now), '1 day ago');
    expect(timeAgo(l, now.subtract(const Duration(days: 4)), now), '4 days ago');
    expect(timeAgo(l, DateTime.utc(2026, 11, 13, 12), now), 'Nov 13');
  });
}
