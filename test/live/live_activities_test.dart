// AN-01: Live Updates (Android) and Live Activities (iPhone). While the app is in the background the
// phone shows a streak that breaks within 6 hours (countdown, opens the chat) and the match still open
// in Vibe/Tag Match; coming back to the app ends them, and so does the moment being over.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/realtime/realtime_manager.dart';
import 'package:vibra_app/features/live/live_activities.dart';

import '../chats/chat_list_test.dart' show FakeChats, chatItem, uid;
import '../helpers.dart';
import '../match/match_test.dart' show FakeMatch, finishSearch, person;
import '../profile/profile_test.dart' show FakeProfile, tapKey;

class FakeHost implements LiveActivityHost {
  final shown = <LiveActivity>[];
  final ended = <LiveKind>[];

  @override
  Future<void> show(LiveActivity a) async => shown.add(a);

  @override
  Future<void> end(LiveKind kind) async => ended.add(kind);
}

Map<String, Object?> _streak(int days, {bool atRisk = true, Duration left = const Duration(hours: 2)}) => {
  'days': days,
  'atRisk': atRisk,
  'endsAt': DateTime.now().toUtc().add(left).toIso8601String(),
};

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

  Future<(FakeHost, ProviderContainer)> open(WidgetTester tester, {FakeChats? chats, FakeMatch? match, bool iPhone = false}) async {
    final host = FakeHost();
    final profile = FakeProfile();
    final app = await pumpVibraApp(
      tester,
      server: (o) => match != null && o.path.contains('/match/') ? match.call(o) : profile.call(o),
      chats: (chats ?? FakeChats(chats: [])).call,
      platform: iPhone ? TargetPlatform.iOS : TargetPlatform.android,
      overrides: [liveActivityHostProvider.overrideWithValue(host), liveAvatarProvider.overrideWithValue((_) async => null)],
    );
    await settle(tester);
    return (host, app.container);
  }

  Future<void> away(WidgetTester tester, ProviderContainer c, bool away) async {
    c.read(appForegroundProvider.notifier).value = !away;
    await settle(tester);
  }

  testWidgets('a streak breaking within 6 hours counts down while the app is away and ends on return', (tester) async {
    final chats = FakeChats(
      chats: [
        chatItem(
          1,
          name: 'Asha',
          streak: _streak(12, left: const Duration(hours: 5)),
        ),
        chatItem(
          2,
          name: 'Omar',
          streak: _streak(4, left: const Duration(hours: 2)),
        ),
        chatItem(3, name: 'Zoya', streak: _streak(30, atRisk: false)),
      ],
    );
    final (host, c) = await open(tester, chats: chats);
    expect(host.shown, isEmpty); // nothing while the app is on screen

    await away(tester, c, true);
    expect(host.shown, hasLength(1));
    final a = host.shown.single;
    expect(a.kind, LiveKind.streak);
    expect(a.title, '4-day streak with Omar'); // the one that breaks first
    expect(a.body, 'Write before the day ends to keep it going.');
    expect(a.endsLabel, 'Ends in');
    expect(a.route, '/chats/${uid(102)}');
    expect(a.endsAt!.difference(DateTime.now()).inMinutes, closeTo(120, 2));
    // The expanded island: the chat its buttons act on, a bar over the last hours, and the buttons' words.
    expect(a.chatId, uid(102));
    expect(a.startsAt, a.endsAt!.subtract(liveStreakWindow));
    expect([a.sendLabel, a.openLabel, a.sentLabel], ['Send a flame', 'Open chat', 'Flame sent. Your streak is safe.']);
    expect(a.toMap(), containsPair('chatId', uid(102)));

    await away(tester, c, false);
    expect(host.ended, [LiveKind.streak]);
  });

  testWidgets('iPhone: the Live Activity starts while the app is on screen (iOS refuses it from the background) and stays', (tester) async {
    final chats = FakeChats(
      chats: [chatItem(2, name: 'Omar', streak: _streak(4))],
    );
    final (host, c) = await open(tester, chats: chats, iPhone: true);
    expect(host.shown.map((a) => a.title), ['4-day streak with Omar']);
    await away(tester, c, true);
    await away(tester, c, false);
    expect(host.shown, hasLength(1)); // not started again
    expect(host.ended, isEmpty);
  });

  testWidgets('no live streak when it is safe, far from its end, or the chat is muted', (tester) async {
    final muted = chatItem(3, name: 'Mia', streak: _streak(9))
      ..['mutedUntil'] = DateTime.now().toUtc().add(const Duration(days: 1)).toIso8601String();
    final chats = FakeChats(
      chats: [
        chatItem(
          1,
          name: 'Asha',
          streak: _streak(12, left: const Duration(hours: 10)),
        ),
        chatItem(2, name: 'Omar', streak: _streak(4, atRisk: false)),
        muted,
      ],
    );
    final (host, c) = await open(tester, chats: chats);
    await away(tester, c, true);
    expect(host.shown, isEmpty);
  });

  testWidgets('the match on screen stays live while away; leaving Match ends it', (tester) async {
    final match = FakeMatch()
      ..queue.add(
        person(
          1,
          'Leela',
          tags: [
            {'id': 10, 'label': 'Pop', 'common': true},
            {'id': 11, 'label': 'Jazz', 'common': true},
          ],
        ),
      );
    final (host, c) = await open(tester, match: match);
    await tapKey(tester, 'discover-vibe-match');
    await finishSearch(tester);

    await away(tester, c, true);
    final a = host.shown.single;
    expect(a.kind, LiveKind.match);
    expect(a.title, "It's a match: Leela");
    expect(a.body, '2 tags in common. Tap to say hi.');
    expect(a.short, 'Match');
    expect(a.endsAt, isNull);
    expect(a.route, isNull); // back to the match screen as it was
    expect(a.sendLabel, isNull); // no buttons on a match

    await away(tester, c, false);
    expect(host.ended, [LiveKind.match]);
    await tapKey(tester, 'match-close');
    await away(tester, c, true);
    expect(host.shown, hasLength(1)); // nothing new once Match is closed
  });
}
