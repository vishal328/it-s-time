// H-06 in the app: the Discover banner from GET /me (no extra request), dismissed for good; a show-once
// popup on launch that never comes back; seen counted through the H-05 queue.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/providers.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

Map<String, Object?> item(String id, {String kind = 'banner', String? slot = 'discover', String frequency = 'once'}) => {
  'id': id,
  'kind': kind,
  'slot': kind == 'popup' ? null : slot,
  'title': kind == 'popup' ? 'New: Verified badge' : 'Diwali week',
  'body': 'Share your lights',
  'button': null,
  'imageUrl': null,
  'route': null,
  'dismissible': true,
  'frequency': frequency,
  'priority': 1,
};

void main() {
  testWidgets('the Discover banner comes with /me; dismissed, it stays gone after a restart', (tester) async {
    final profile = FakeProfile()..me['announcements'] = [item('11111111-1111-4111-8111-111111111111')];
    final calls = <String>[];
    final db = memoryDb();
    final app = await pumpVibraApp(
      tester,
      db: db,
      server: (o) {
        calls.add(o.path);
        return profile.call(o);
      },
    );
    await settle(tester);
    expect(find.text('Diwali week'), findsOneWidget);
    expect(calls.where((p) => p.contains('announcement')), isEmpty); // no extra request
    // Seen goes to the H-05 queue.
    final queued = await tester.runAsync(() => (app.container.read(databaseProvider)).select(db.analyticsQueue).get());
    expect(queued!.where((e) => e.name == 'banner.seen').map((e) => jsonDecode(e.propsJson)['announcementId']), [
      '11111111-1111-4111-8111-111111111111',
    ]);

    await tapKey(tester, 'announcement-close-11111111-1111-4111-8111-111111111111');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(find.text('Diwali week'), findsNothing);

    // A new launch with the same phone database.
    await pumpVibraApp(tester, db: db, server: profile.call);
    await settle(tester);
    expect(find.text('Diwali week'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a show-once popup opens on launch and does not come back', (tester) async {
    final profile = FakeProfile()..me['announcements'] = [item('22222222-2222-4222-8222-222222222222', kind: 'popup')];
    final db = memoryDb();
    await pumpVibraApp(tester, db: db, server: profile.call);
    await settle(tester);
    expect(find.byKey(const Key('announcement-popup')), findsOneWidget);
    expect(find.text('New: Verified badge'), findsOneWidget);
    await tapKey(tester, 'announcement-close-22222222-2222-4222-8222-222222222222');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(find.byKey(const Key('announcement-popup')), findsNothing);

    await pumpVibraApp(tester, db: db, server: profile.call);
    await settle(tester);
    expect(find.byKey(const Key('announcement-popup')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
