// E-10 in the app: S19 says what each type means; S26 switches save on the server (shown at once,
// rolled back on failure) and quiet hours save with the phone's offset.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/ui/vibra_toggle.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import 'notifications_test.dart' show FakeNotifications, notif;

class FakeSettings extends FakeNotifications {
  FakeSettings(super.items);
  Map<String, Object?> types = {
    for (final t in [
      'follow',
      'like',
      'comment',
      'reply',
      'visitor',
      'achievement',
      'soulmate',
      'request',
      'message',
      'call',
      'news',
      'reminders',
      'picks',
      'live',
      'streak',
      'recap',
    ])
      t: true,
  };
  Map<String, Object?>? quiet;
  final puts = <Map>[];
  bool fail = false;

  @override
  FakeResponse call(RequestOptions o) {
    if (o.path.endsWith('/me/notification-settings')) {
      if (o.method == 'PUT') {
        if (fail) return const FakeResponse(500, {'code': 'INTERNAL', 'message': 'x'});
        final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
        puts.add(body);
        types = {...types, ...?(body['types'] as Map?)?.cast<String, Object?>()};
        if (body.containsKey('quietHours')) quiet = (body['quietHours'] as Map?)?.cast<String, Object?>();
      }
      return FakeResponse(200, {'types': types, 'quietHours': quiet});
    }
    return super.call(o);
  }
}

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

  testWidgets('S19 says what each type means', (tester) async {
    final server = FakeSettings([
      notif('a', 'social.follow', route: '/users/x'),
      notif('b', 'post.like', count: 20, route: '/posts/p'),
      notif('c', 'post.comment', body: 'Love this!', route: '/posts/p'),
      notif('d', 'achievement.unlocked', body: 'First Post', route: '/profile/achievements'),
      notif('e', 'soulmate.letter', body: 'U', route: '/chats/c'),
    ]);
    final app = await pumpVibraApp(tester, server: FakeProfile().call, notifications: server.call);
    await settle(tester);
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    expect(find.textContaining('started following you'), findsOneWidget);
    expect(find.textContaining('and 19 others liked your post'), findsOneWidget);
    expect(find.textContaining('commented: Love this!'), findsOneWidget);
    expect(find.textContaining('You earned First Post'), findsOneWidget);
    expect(find.textContaining('unlocked the letter "U"'), findsOneWidget);
  });

  testWidgets('S26: a switch saves at once; a failure rolls it back; quiet hours save with the offset', (tester) async {
    final server = FakeSettings([]);
    final app = await pumpVibraApp(tester, server: FakeProfile().call, notifications: server.call);
    await settle(tester);
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    await tapKey(tester, 'notification-settings');
    expect(find.text('New followers'), findsOneWidget);
    await tapKey(tester, 'notify-like');
    expect(server.puts.last, {
      'types': {'like': false},
    });

    server.fail = true;
    // Grouped now: New followers sits above Likes, so scroll back up to it.
    await tester.dragUntilVisible(find.byKey(const Key('notify-follow')), find.byType(ListView), const Offset(0, 300));
    await tapKey(tester, 'notify-follow');
    expect(tester.widget<VibraToggle>(find.byKey(const Key('notify-follow'))).value, true);
    expect(find.text("Couldn't save that. Try again."), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    server.fail = false;
    await tester.dragUntilVisible(find.byKey(const Key('quiet-hours')), find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tapKey(tester, 'quiet-hours');
    final q = server.puts.last['quietHours'] as Map;
    expect(q['enabled'], true);
    expect(q['start'], '22:00');
    expect(q['tzOffsetMinutes'], DateTime.now().timeZoneOffset.inMinutes);
    expect(find.byKey(const Key('quiet-start')), findsOneWidget);
  });

  testWidgets('S26: away reminders (re-engagement nudges) can be switched off', (tester) async {
    final server = FakeSettings([]);
    final app = await pumpVibraApp(tester, server: FakeProfile().call, notifications: server.call);
    await settle(tester);
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    await tapKey(tester, 'notification-settings');
    await tester.ensureVisible(find.byKey(const Key('notify-reminders')));
    expect(find.text('Reminders when you are away'), findsOneWidget);
    await tapKey(tester, 'notify-reminders');
    expect(server.puts.last, {
      'types': {'reminders': false},
    });
  });

  testWidgets('S26: the R-01 re-engagement switches show and each can be switched off', (tester) async {
    final server = FakeSettings([]);
    final app = await pumpVibraApp(tester, server: FakeProfile().call, notifications: server.call);
    await settle(tester);
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    await tapKey(tester, 'notification-settings');
    for (final (t, label) in [('picks', 'Daily picks'), ('live', 'Live activity'), ('streak', 'Chat streaks'), ('recap', 'Weekly recap')]) {
      await tester.ensureVisible(find.byKey(Key('notify-$t')));
      expect(find.text(label), findsOneWidget);
      await tapKey(tester, 'notify-$t');
      expect(server.puts.last, {
        'types': {t: false},
      });
    }
  });

  testWidgets('S26: News and offers (H-04 campaigns) can be switched off', (tester) async {
    final server = FakeSettings([]);
    final app = await pumpVibraApp(tester, server: FakeProfile().call, notifications: server.call);
    await settle(tester);
    app.container.read(routerProvider).push('/notifications');
    await settle(tester);
    await tapKey(tester, 'notification-settings');
    await tester.ensureVisible(find.byKey(const Key('notify-news')));
    expect(find.text('News and offers'), findsOneWidget);
    await tapKey(tester, 'notify-news');
    expect(server.puts.last, {
      'types': {'news': false},
    });
  });
}
