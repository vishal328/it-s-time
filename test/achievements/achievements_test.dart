// E-08: S20 shows the server's badges (earned art or locked art), the count and progress; the profile
// row shows N/8 and opens S20. Unlocks come from the server, so a reinstall keeps them.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

Map<String, Object?> badge(String code, String name, {bool on = false, int progress = 0, int threshold = 1}) => {
  'code': code,
  'name': name,
  'description': 'Do the thing',
  'unlocked': on,
  'unlockedAt': on ? '2026-12-01T09:00:00.000Z' : null,
  'progress': progress,
  'threshold': threshold,
};

FakeResponse Function(RequestOptions) badges(List<Map<String, Object?>> items) =>
    (_) => FakeResponse(200, {'unlocked': items.where((b) => b['unlocked'] == true).length, 'total': items.length, 'items': items});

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

  final items = [
    badge('first-hello', 'First Hello', on: true),
    badge('first-post', 'First Post'),
    badge('explorer', 'Explorer', progress: 7, threshold: 20),
  ];

  testWidgets('S20: the count, earned and locked art, and progress', (tester) async {
    final app = await pumpVibraApp(tester, server: FakeProfile().call, achievements: badges(items));
    await settle(tester);
    app.container.read(routerProvider).push('/profile/achievements');
    await settle(tester);
    expect(find.text('1 of 3 unlocked'), findsOneWidget);
    expect(find.byKey(const Key('badge-art-first-hello-on')), findsOneWidget);
    expect(find.byKey(const Key('badge-art-first-post-off')), findsOneWidget);
    expect(find.textContaining('Unlocked'), findsOneWidget);
    expect(find.text('7/20'), findsOneWidget);
  });

  testWidgets('My profile: Activity → Achievements N/8 opens S20', (tester) async {
    final app = await pumpVibraApp(tester, server: FakeProfile().call, achievements: badges(items));
    await settle(tester);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'my-tab-activity');
    await tester.scrollUntilVisible(find.byKey(const Key('profile-achievements')), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('1/3'), findsOneWidget);
    await tapKey(tester, 'profile-achievements');
    expect(find.text('1 of 3 unlocked'), findsOneWidget);
  });
}
