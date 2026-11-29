import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/config/config_repository.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/features/dev/component_gallery.dart';
import 'package:vibra_app/features/launch/launch_screens.dart';

import 'helpers.dart';

void main() {
  testWidgets('fetches the config on launch and opens the app', (tester) async {
    final app = await pumpVibraApp(tester, server: (_) => FakeResponse(200, publicConfig()));
    expect(find.byType(ComponentGallery), findsOneWidget);
    expect(app.adapter.requests.where((r) => isPath(r, 'config')), hasLength(1));
  });

  testWidgets('maintenance shows the admin message', (tester) async {
    await pumpVibraApp(tester, server: (_) => FakeResponse(200, publicConfig(maintenance: true, message: 'Back at 10:00')));
    expect(find.byType(MaintenanceScreen), findsOneWidget);
    expect(find.text('Back at 10:00'), findsOneWidget);
  });

  testWidgets('a minimum version above the installed one shows the force-update screen', (tester) async {
    await pumpVibraApp(
      tester,
      installedVersion: '1.0.0',
      platform: TargetPlatform.iOS,
      server: (_) => FakeResponse(200, publicConfig(minIos: '1.2.0', minAndroid: '1.0.0')),
    );
    expect(find.byType(ForceUpdateScreen), findsOneWidget);
    expect(find.text('Your version 1.0.0 · needed 1.2.0'), findsOneWidget);
    expect(find.textContaining('App Store'), findsOneWidget);
  });

  testWidgets('"Try again" refetches: when the admin lowers the minimum, the app opens', (tester) async {
    var min = '9.0.0';
    final app = await pumpVibraApp(tester, server: (_) => FakeResponse(200, publicConfig(minAndroid: min)));
    expect(find.byType(ForceUpdateScreen), findsOneWidget);
    min = '1.0.0';
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.byType(ComponentGallery), findsOneWidget);
    expect(app.adapter.requests.where((r) => isPath(r, 'config')), hasLength(2));
  });

  testWidgets('works offline with the cached config', (tester) async {
    final db = memoryDb();
    // First launch online caches a config that requires 1.0.0.
    final first = await pumpVibraApp(tester, db: db, server: (_) => FakeResponse(200, publicConfig(minAndroid: '1.0.0')));
    expect(find.byType(ComponentGallery), findsOneWidget);
    first.container.dispose();
    await tester.pumpWidget(const SizedBox());

    // Second launch offline: the cached config still opens the app.
    final second = await pumpVibraApp(tester, db: db, server: (_) => const FakeResponse(500));
    second.adapter.offline = true;
    second.container.invalidate(configProvider);
    await settle(tester);
    expect(find.byType(ComponentGallery), findsOneWidget);
    expect(second.container.read(configProvider).value!.source, ConfigSource.cache);
  });
}
