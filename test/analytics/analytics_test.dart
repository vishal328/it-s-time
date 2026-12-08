// H-05 in the app: allowed events are queued in Drift and go in one batch (not one call each); the
// server's "share: false" stops them; offline keeps them for the next batch.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/analytics/analytics.dart';
import 'package:vibra_app/core/providers.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile;

void main() {
  testWidgets('five events, one batch; others dropped; share off stops; offline keeps them', (tester) async {
    final batches = <List>[];
    var share = true;
    var offline = false;
    final profile = FakeProfile();
    final app = await pumpVibraApp(
      tester,
      server: (o) {
        if (o.path.endsWith('/analytics/batch')) {
          if (offline) throw DioException.connectionError(requestOptions: o, reason: 'offline');
          final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
          batches.add(body['events'] as List);
          return FakeResponse(200, {'accepted': (body['events'] as List).length, 'share': share});
        }
        return profile.call(o);
      },
    );
    await settle(tester);
    final a = app.container.read(analyticsProvider);
    final db = app.container.read(databaseProvider);
    await tester.runAsync(() async {
      for (var i = 0; i < 5; i++) {
        await a.track('screen.view', {'screen': 's$i'});
      }
      await a.track('not.allowed');
      offline = true;
      await a.flush();
      expect(await db.select(db.analyticsQueue).get(), hasLength(5)); // kept for the next batch
      offline = false;
      await a.flush();
    });
    expect(batches, hasLength(1));
    expect(batches.single.map((e) => (e as Map)['name']).toSet(), {'screen.view'});
    expect(batches.single, hasLength(5));

    await tester.runAsync(() async {
      expect(await db.select(db.analyticsQueue).get(), isEmpty);
      share = false;
      await a.track('app.open');
      await a.flush();
      await a.track('app.open');
      expect(await db.select(db.analyticsQueue).get(), isEmpty);
    });
    expect(batches, hasLength(2));
  });

  test('push.opened carries a campaign push\'s id (H-04), and only the type otherwise', () {
    expect(pushOpenedProps({'type': 'campaign', 'route': '/', 'campaignId': 'c-1'}), {'type': 'campaign', 'campaignId': 'c-1'});
    expect(pushOpenedProps({'type': 'post.like', 'route': '/posts/1'}), {'type': 'post.like'});
    expect(pushOpenedProps({}), {'type': 'unknown'});
    // R-01: a re-engagement push's id goes back so the server can ease off ignored pushes.
    expect(
      pushOpenedProps({'type': 'engagement.picks', 'route': '/', 'pushId': 'p-1'}),
      {'type': 'engagement.picks', 'pushId': 'p-1'},
    );
  });
}
