// Offline support: Discover and Notifications open from the last saved page when the API cannot be
// reached, the app shows it is offline, and the screen refreshes by itself once the API answers again.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/offline/network_status.dart';

import '../discover/discover_test.dart' show FakeDiscover;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile;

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

  // The strip's shown height (0 when hidden): it pushes the screen down rather than covering it.
  double bannerOpacity(WidgetTester tester) {
    final strip = find.byKey(const Key('offline-banner'));
    if (strip.evaluate().isEmpty) return 0;
    return tester.getSize(find.ancestor(of: strip, matching: find.byType(ClipRect)).first).height / 30;
  }

  testWidgets('Discover opens from the saved list offline, says so, and refreshes when back online', (tester) async {
    final db = memoryDb();
    final online = FakeDiscover(people: 3);
    await pumpVibraApp(tester, server: FakeProfile().call, discover: online.call, db: db);
    await settle(tester);
    expect(find.text('Person 0, 20'), findsOneWidget);
    expect(bannerOpacity(tester), 0);

    await tester.pumpWidget(const SizedBox());
    // No connection at all: every request fails until [reachable].
    var reachable = false;
    final later = FakeDiscover(people: 3)..all.first['displayName'] = 'Fresh';
    final profile = FakeProfile();
    FakeResponse Function(RequestOptions) gated(FakeResponse Function(RequestOptions) h) =>
        (o) => reachable ? h(o) : throw DioException.connectionError(requestOptions: o, reason: 'offline');
    final app = await pumpVibraApp(tester, server: gated(profile.call), db: db, discover: gated(later.call));
    await settle(tester);
    expect(find.text('Person 0, 20'), findsOneWidget); // the saved list
    expect(app.container.read(networkStatusProvider), false);
    expect(bannerOpacity(tester), 1);
    expect(find.textContaining("You're offline. Showing saved content.", findRichText: true), findsOneWidget);

    // The connection is back: the next API answer (here the realtime socket) refreshes the list.
    reachable = true;
    app.container.read(networkStatusProvider.notifier).report(true);
    await settle(tester);
    expect(find.text('Fresh, 20'), findsOneWidget);
    expect(bannerOpacity(tester), 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('with nothing saved, offline Discover shows its error as before', (tester) async {
    await pumpVibraApp(
      tester,
      server: FakeProfile().call,
      discover: (o) => throw DioException.connectionError(requestOptions: o, reason: 'offline'),
    );
    await settle(tester);
    expect(find.text('Person 0, 20'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });
}
