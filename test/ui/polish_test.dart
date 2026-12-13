// UI polish: other people's profiles show their posts (or "No posts yet"), a long tag list on your
// profile starts folded, and Discover never says "0 active now".
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/firebase/telemetry.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/ui/scroll_fab.dart';

import '../discover/discover_test.dart' show FakeDiscover;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import '../profile/user_profile_test.dart' show omarId, server;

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

  testWidgets('someone with no posts: their profile says so under Posts', (tester) async {
    final base = server();
    final app = await pumpVibraApp(
      tester,
      server: (RequestOptions o) => isPath(o, 'users/$omarId/posts') ? const FakeResponse(200, {'items': [], 'nextCursor': null}) : base(o),
    );
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    await tapKey(tester, 'user-tab-posts');
    await tester.scrollUntilVisible(find.byKey(const Key('user-posts-empty')), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('No posts yet'), findsOneWidget);
    // Analytics gets the route pattern, never the person's ID.
    expect(Telemetry.current, '/users/:id');
  });

  testWidgets('more than 8 tags start folded on your profile; See more opens them', (tester) async {
    final profile = FakeProfile();
    profile.me = {
      ...profile.me,
      'tagIds': [1, 10, 11, 12, 20, 1, 10, 11, 12],
    };
    await pumpVibraApp(tester, server: profile.call);
    await tester.tap(find.bySemanticsLabel('Profile').last);
    await settle(tester);
    await tapKey(tester, 'my-tab-tags');
    await tester.scrollUntilVisible(find.byKey(const Key('profile-tags-more')), 200, scrollable: find.byType(Scrollable).first);
    await tapKey(tester, 'profile-tags-more');
    expect(find.byKey(const Key('profile-tags-more')), findsNothing);
  });

  testWidgets('Discover with nobody online shows what it is for, not "0 active now"', (tester) async {
    await pumpVibraApp(tester, server: FakeProfile().call, discover: FakeDiscover(people: 3).call);
    expect(find.text('0 active now'), findsNothing);
    expect(find.text('Find people who match your vibe'), findsOneWidget);
  });

  testWidgets('a floating button steps aside while scrolling down, ignores a tiny reverse, and returns on the way up', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScrollFab(
            body: ListView(children: [for (var i = 0; i < 80; i++) SizedBox(height: 60, child: Text('row $i'))]),
            fab: const SizedBox(key: Key('fab'), width: 50, height: 50),
          ),
        ),
      ),
    );
    bool shown() =>
        tester
            .widget<IgnorePointer>(find.ancestor(of: find.byKey(const Key('fab')), matching: find.byType(IgnorePointer)).first)
            .ignoring ==
        false;
    expect(shown(), isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(shown(), isFalse);
    // A finger lifting off can nudge the list back a few pixels: still out of the way.
    await tester.drag(find.byType(ListView), const Offset(0, 10));
    await tester.pumpAndSettle();
    expect(shown(), isFalse);
    await tester.drag(find.byType(ListView), const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(shown(), isTrue);
    // All the way back to the top, and a pull past it (refresh): the button stays.
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(tester.widget<ListView>(find.byType(ListView)).controller?.offset ?? 0, 0);
    expect(shown(), isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(shown(), isTrue);
  });

  testWidgets('pulling your profile down past its top shows the header colours, not a blank band', (tester) async {
    await pumpVibraApp(tester, server: FakeProfile().call);
    await tester.tap(find.bySemanticsLabel('Profile').last);
    await settle(tester);
    double fill() => tester.getSize(find.byKey(const Key('header-backdrop'))).height;
    final before = fill();
    final g = await tester.startGesture(tester.getCenter(find.byType(Scrollable).first));
    await g.moveBy(const Offset(0, 60));
    await g.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(fill(), greaterThan(before));
    await g.up();
    await settle(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('first start: your profile is fetched once, not twice', (tester) async {
    final profile = FakeProfile();
    var gets = 0;
    await pumpVibraApp(
      tester,
      server: (RequestOptions o) {
        if (o.method == 'GET' && isPath(o, 'me')) gets++;
        return profile.call(o);
      },
    );
    await settle(tester);
    expect(gets, 1);
  });
}
