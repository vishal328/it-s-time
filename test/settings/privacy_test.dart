// S-02 in the app: the gear on S14 opens S24; S25's switches save on the server at once and roll back
// on failure; Who can message me picks from a sheet; a sensitive category's switch saves its visibility.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/ui/vibra_toggle.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

class FakePrivacy {
  final profile = FakeProfile();
  Map<String, Object?> settings = {
    'showOnline': true,
    'discoverable': true,
    'readReceipts': true,
    'showSoulmate': true,
    'showAsVisitor': true,
    'whoCanMessage': 'requests',
  };
  final patches = <Map>[];
  final visibility = <Map>[];
  bool fail = false;

  FakeResponse call(RequestOptions o) {
    if (o.path.endsWith('/me/settings')) {
      if (o.method == 'PATCH') {
        if (fail) return const FakeResponse(500, {'code': 'INTERNAL', 'message': 'x'});
        final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
        patches.add(body);
        settings = {...settings, ...body.cast<String, Object?>()};
      }
      return FakeResponse(200, settings);
    }
    if (o.path.endsWith('/me/tag-visibility')) {
      visibility.add((o.data is String ? jsonDecode(o.data as String) : o.data) as Map);
    }
    return profile.call(o);
  }
}

void main() {
  Future<FakePrivacy> openPrivacy(WidgetTester tester) async {
    final server = FakePrivacy();
    final app = await pumpVibraApp(tester, server: server.call);
    await settle(tester);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'profile-settings');
    expect(find.text('Settings'), findsOneWidget);
    await tapSetting(tester, 'settings-privacy');
    expect(find.text('Show online status'), findsOneWidget);
    return server;
  }

  testWidgets('S25: a switch saves at once; a failure rolls it back with a toast', (tester) async {
    final server = await openPrivacy(tester);
    await tapKey(tester, 'privacy-discoverable');
    expect(server.patches.last, {'discoverable': false});
    expect(tester.widget<VibraToggle>(find.byKey(const Key('privacy-discoverable'))).value, false);

    server.fail = true;
    await tapKey(tester, 'privacy-showOnline');
    expect(tester.widget<VibraToggle>(find.byKey(const Key('privacy-showOnline'))).value, true);
    expect(find.text("Couldn't save that. Try again."), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('S25: Who can message me opens a sheet of four and saves the pick', (tester) async {
    final server = await openPrivacy(tester);
    expect(find.text('Everyone (request)'), findsOneWidget);
    await tapKey(tester, 'privacy-who');
    for (final label in ['Everyone (open)', 'People I follow', 'Nobody']) {
      expect(find.text(label), findsOneWidget);
    }
    await tapKey(tester, 'who-following');
    expect(server.patches.last, {'whoCanMessage': 'following'});
    expect(find.text('People I follow'), findsOneWidget);
  });

  testWidgets('S25: a sensitive category shows on the profile when switched on', (tester) async {
    final server = await openPrivacy(tester);
    expect(find.text('Show Identity on profile'), findsOneWidget);
    expect(find.text('Only you · never used for matching'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('privacy-tag-identity')));
    await tester.tap(find.byKey(const Key('privacy-tag-identity')));
    // The profile outbox writes to Drift: let real async run.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(server.visibility.last, {'identity': true});
    expect(find.text('Visible to others'), findsOneWidget);
  });
}

/// Settings is longer than the test screen: scroll to the row, then tap it.
Future<void> tapSetting(WidgetTester tester, String key) async {
  await tester.scrollUntilVisible(find.byKey(Key(key)), 200, scrollable: find.byType(Scrollable).last);
  await tapKey(tester, key);
}
