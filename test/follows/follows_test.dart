// E-01: Follow on S07 (optimistic, rolled back on error), S17 lists (paged, Follow back, empty state)
// and the counts on S07 and S14 opening the lists.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/ui/empty_state.dart';
import 'package:vibra_app/core/ui/vibra_chips.dart';
import 'package:vibra_app/features/follows/data/follows_controller.dart';
import 'package:vibra_app/features/follows/presentation/follows_screen.dart';

import '../helpers.dart';
import '../onboarding/onboarding_flow_test.dart' show FakeOnboarding;
import '../profile/profile_test.dart' show FakeProfile;
import '../profile/user_profile_test.dart' show omar, omarId;

Map<String, Object?> fan(int i, {bool followsYou = false, bool isFollowing = false}) => {
  'id': '44444444-4444-4444-8444-${i.toString().padLeft(12, '0')}',
  'handle': 'fan$i',
  'displayName': 'Fan $i',
  'bio': 'Bio of fan $i',
  'flag': i.isEven ? '🇮🇳' : null,
  'avatar': {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'},
  'isFollowing': isFollowing,
  'followsYou': followsYou,
  'isMe': false,
};

class FakeFollows {
  bool following = false;
  int followers = 41;
  FakeResponse? refuse;
  final writes = <String>[];
  final lists = <String>[];
  final me = FakeProfile().me;

  FakeResponse call(RequestOptions o) {
    if (isPath(o, 'config')) return FakeResponse(200, publicConfig());
    if (isPath(o, 'catalog/tags')) return FakeResponse(200, FakeOnboarding.tagCatalog());
    if (isPath(o, '/me')) return FakeResponse(200, me);
    if (isPath(o, 'users/$omarId')) {
      return FakeResponse(200, {
        ...omar(),
        'isFollowing': following,
        'counters': {'followers': followers, 'following': 9, 'posts': 3},
      });
    }
    if (o.path.contains('/follows/')) {
      writes.add('${o.method} ${o.path.split('/').last}');
      if (refuse != null) return refuse!;
      final next = o.method == 'POST';
      if (next != following) followers += next ? 1 : -1;
      following = next;
      return FakeResponse(200, {'isFollowing': following, 'followsYou': false, 'followers': followers});
    }
    if (o.path.endsWith('/followers') || o.path.endsWith('/following')) {
      final cursor = o.queryParameters['cursor'] as String?;
      lists.add('${o.path.split('/api/v1').last}${cursor == null ? '' : '?$cursor'}');
      if (o.path.endsWith('/following')) return const FakeResponse(200, {'items': [], 'nextCursor': null});
      return cursor == null
          ? FakeResponse(200, {
              'items': [fan(0, followsYou: true), for (var i = 1; i < 30; i++) fan(i)],
              'nextCursor': 'page2',
            })
          : FakeResponse(200, {
              'items': [for (var i = 30; i < 35; i++) fan(i)],
              'nextCursor': null,
            });
    }
    return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'No such person', 'details': null});
  }
}

/// Lets toasts (1.8 s) finish so no timer is left at the end of a test.
Future<void> afterToast(WidgetTester tester) => tester.pump(const Duration(seconds: 2));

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

  String stat(WidgetTester tester, int i) =>
      tester.widgetList<Text>(find.descendant(of: find.byKey(Key('user-stat-$i')), matching: find.byType(Text))).first.data!;

  testWidgets('Follow on S07 shows at once, counts you, and Following unfollows', (tester) async {
    final server = FakeFollows();
    final app = await pumpVibraApp(tester, server: server.call);
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    expect(find.text('+ Follow'), findsOneWidget);
    expect(stat(tester, 0), '41');

    await tester.tap(find.byKey(const Key('user-follow')));
    await tester.pump();
    // Before the server answers.
    expect(find.text('Following'), findsWidgets);
    expect(stat(tester, 0), '42');
    await settle(tester);
    expect(server.writes, ['POST $omarId']);
    expect(find.text('Following Omar'), findsOneWidget);
    await afterToast(tester);

    await tester.tap(find.byKey(const Key('user-follow')));
    await settle(tester);
    expect(server.writes, ['POST $omarId', 'DELETE $omarId']);
    expect(find.text('+ Follow'), findsOneWidget);
    expect(stat(tester, 0), '41');
    expect(find.text('Unfollowed'), findsOneWidget);
    await afterToast(tester);
  });

  testWidgets('a follow the server refuses goes back and says so', (tester) async {
    final server = FakeFollows()..refuse = const FakeResponse(422, {'code': 'CANNOT_FOLLOW_SELF', 'message': 'No', 'details': null});
    final app = await pumpVibraApp(tester, server: server.call);
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    await tester.tap(find.byKey(const Key('user-follow')));
    await settle(tester);
    expect(find.text('+ Follow'), findsOneWidget);
    expect(stat(tester, 0), '41');
    expect(find.text("That didn't work. Please try again."), findsOneWidget);
    await afterToast(tester);
  });

  testWidgets('S17: Followers from S07, Follow back, one request per page, then the Following tab', (tester) async {
    final server = FakeFollows();
    final app = await pumpVibraApp(tester, server: server.call);
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    await tester.tap(find.byKey(const Key('user-stat-0')));
    await settle(tester);
    expect(find.byType(FollowsScreen), findsOneWidget);
    expect(find.textContaining('Fan 0', findRichText: true), findsOneWidget);
    expect(find.text('Follow back'), findsOneWidget);
    expect(server.lists, ['/users/$omarId/followers']);

    // Follow back from the row.
    final first = fan(0)['id']! as String;
    await tester.tap(find.byKey(Key('follow-$first')));
    await settle(tester);
    expect(server.writes.single, 'POST $first');
    await afterToast(tester);

    // Scrolling to the end loads page 2 once; there is no page 3.
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byKey(const Key('follows-list')), const Offset(0, -2500));
      await settle(tester);
    }
    expect(server.lists, ['/users/$omarId/followers', '/users/$omarId/followers?page2']);
    expect(find.textContaining('Fan 34', findRichText: true), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(VibraSegment<FollowListKind>), matching: find.text('Following')));
    await settle(tester);
    expect(server.lists.last, '/users/$omarId/following');
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('S14: tapping your counts opens your lists', (tester) async {
    final server = FakeFollows();
    final app = await pumpVibraApp(tester, server: server.call);
    app.container.read(routerProvider).go(Routes.profile);
    await settle(tester);
    await tester.tap(find.byKey(const Key('my-stat-1')));
    await settle(tester);
    expect(find.byType(FollowsScreen), findsOneWidget);
    expect(server.lists, ['/users/${testUser.id}/following']);
  });
}
