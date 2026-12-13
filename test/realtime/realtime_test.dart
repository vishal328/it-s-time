// D-01: one connection while signed in and in the foreground, reconnect with backoff, token renewal
// on UNAUTHORIZED, and presence on S07 (dot and "Online") from subscribe and live events.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/realtime/realtime_manager.dart';
import 'package:vibra_app/core/realtime/realtime_transport.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/avatar/vibra_avatar.dart';

import '../fake_realtime.dart';
import '../helpers.dart';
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

  testWidgets('connects with the saved token while signed in, closes in the background, reopens on resume', (tester) async {
    final app = await pumpVibraApp(tester, server: server());
    final socket = app.realtime;
    expect(app.container.read(realtimeProvider), RealtimeStatus.online);
    expect(socket.opened, hasLength(1));
    // The launch refresh renewed the session to access-2.
    expect(socket.current!.token, 'access-2');

    app.container.read(appForegroundProvider.notifier).value = false;
    await settle(tester);
    expect(socket.current, isNull);
    expect(app.container.read(realtimeProvider), RealtimeStatus.offline);

    app.container.read(appForegroundProvider.notifier).value = true;
    await settle(tester);
    expect(socket.opened, hasLength(2));
    expect(app.container.read(realtimeProvider), RealtimeStatus.online);
  });

  testWidgets('confirms each message from someone else (message.received), never its own', (tester) async {
    final app = await pumpVibraApp(tester, server: server());
    final socket = app.realtime.current!;
    const chat = '00000000-0000-4000-8000-000000000101';
    socket.push('message.new', {'id': '7', 'chatId': chat, 'senderId': omarId, 'kind': 'text', 'text': 'hi'});
    socket.push('message.new', {'id': '8', 'chatId': chat, 'senderId': testUser.id, 'kind': 'text', 'text': 'me'});
    await settle(tester);
    expect(socket.emitted.where((e) => e.$1 == 'message.received').map((e) => e.$2).toList(), [
      {'chatId': chat, 'messageId': '7'},
    ]);
  });

  testWidgets('no connection while signed out', (tester) async {
    final app = await pumpVibraApp(tester, server: server(), signedInAs: null);
    expect(app.realtime.opened, isEmpty);
    expect(app.container.read(realtimeProvider), RealtimeStatus.offline);
  });

  testWidgets('a dropped connection comes back after a backoff and subscribes again', (tester) async {
    final app = await pumpVibraApp(tester, server: server());
    final socket = app.realtime;
    socket.online.add(omarId);
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    expect(socket.current!.subscribed, [omarId]);

    final first = socket.current!;
    socket.reachable = false;
    first.drop();
    await tester.pump();
    expect(app.container.read(realtimeProvider), RealtimeStatus.connecting);
    // Offline while disconnected.
    expect(tester.widget<VibraAvatar>(find.byType(VibraAvatar).first).online, isFalse);
    // First retry within 1 s (with jitter).
    await tester.pump(const Duration(seconds: 1));
    expect(socket.opened, hasLength(2));

    socket.reachable = true;
    socket.current!.drop();
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(app.container.read(realtimeProvider), RealtimeStatus.online);
    expect(socket.current!.subscribed, [omarId]);
    expect(tester.widget<VibraAvatar>(find.byType(VibraAvatar).first).online, isTrue);
  });

  testWidgets('UNAUTHORIZED renews the token once, then connects with the new one', (tester) async {
    final realtime = FakeRealtimeTransport()..refuse = 'UNAUTHORIZED';
    var refreshes = 0;
    final app = await pumpVibraApp(
      tester,
      server: server(),
      realtime: realtime,
      refresh: () {
        refreshes++;
        if (refreshes == 2) realtime.refuse = null;
        return FakeResponse(200, authSession(testUser, access: 'access-$refreshes'));
      },
    );
    await settle(tester);
    // Launch refresh, then one renewal after the refusal.
    expect(refreshes, 2);
    expect(realtime.current!.token, 'access-2');
    expect(app.container.read(realtimeProvider), RealtimeStatus.online);
  });

  testWidgets('S07 shows the dot and "Online", and follows live presence events', (tester) async {
    final app = await pumpVibraApp(tester, server: server());
    app.realtime.online.add(omarId);
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    String place() => tester.widget<Text>(find.byKey(const Key('user-place'))).textSpan!.toPlainText();
    expect(place(), 'Pune, India · Online');
    expect(tester.widget<VibraAvatar>(find.byType(VibraAvatar).first).online, isTrue);

    app.realtime.current!.push('presence', {'userId': omarId, 'online': false});
    await tester.pump();
    expect(place(), 'Pune, India');
    expect(tester.widget<VibraAvatar>(find.byType(VibraAvatar).first).online, isFalse);

    // Leaving the screen unsubscribes.
    app.container.read(routerProvider).pop();
    await settle(tester);
    expect(app.realtime.current!.emitted.where((e) => e.$1 == 'presence:unsubscribe').map((e) => (e.$2! as Map)['userIds']), [
      [omarId],
    ]);
  });

  test('WSS only; plain ws:// only to a local server in a dev build', () {
    expect(realtimeUrlAllowed('wss://api.vibra.app', dev: false), isTrue);
    expect(realtimeUrlAllowed('ws://api.vibra.app', dev: false), isFalse);
    expect(realtimeUrlAllowed('ws://api.vibra.app', dev: true), isFalse);
    expect(realtimeUrlAllowed('ws://localhost:3000', dev: true), isTrue);
    expect(realtimeUrlAllowed('ws://10.0.2.2:3000', dev: true), isTrue);
    expect(realtimeUrlAllowed('ws://localhost:3000', dev: false), isFalse);
    expect(realtimeUrlAllowed('', dev: true), isFalse);
  });

  test('backoff doubles from 1 s up to 30 s', () {
    expect([for (var i = 0; i < 7; i++) RealtimeManager.backoff(i).inSeconds], [1, 2, 4, 8, 16, 30, 30]);
  });
}
