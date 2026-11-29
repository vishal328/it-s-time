import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/push/push_backend.dart';
import 'package:vibra_app/core/push/push_providers.dart';
import 'package:vibra_app/features/dev/component_gallery.dart';
import 'package:vibra_app/features/dev/push_test_screen.dart';

import 'core/push_service_test.dart' show FakePushBackend;
import 'helpers.dart';

void main() {
  testWidgets('tapping a push with route /dev/push opens the Push test screen', (tester) async {
    final backend = FakePushBackend();
    final app = await pumpVibraApp(tester, server: (_) => FakeResponse(200, publicConfig()), pushBackend: backend);
    expect(find.byType(ComponentGallery), findsOneWidget);
    expect(app.container.read(pushServiceProvider).backend, same(backend));

    backend.openedCtl.add(const PushMessage(title: 'Vibra test', body: 'Tap to open', data: {'route': '/dev/push'}));
    await settle(tester);
    expect(find.byType(PushTestScreen), findsOneWidget);
    expect(find.text('Vibra test'), findsOneWidget);
  });

  testWidgets('a push for a screen the app does not have changes nothing', (tester) async {
    final backend = FakePushBackend();
    await pumpVibraApp(tester, server: (_) => FakeResponse(200, publicConfig()), pushBackend: backend);
    backend.openedCtl.add(const PushMessage(title: 'x', data: {'route': '/no/such/screen'}));
    await settle(tester);
    expect(find.byType(ComponentGallery), findsOneWidget);
  });
}
