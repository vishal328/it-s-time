// AN-01: Live Updates (Android) and Live Activities (iPhone). While the app is in the background the
// phone shows a streak that breaks within 6 hours (countdown, opens the chat) and the match still open
// in Vibe/Tag Match; coming back to the app ends them, and so does the moment being over.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/realtime/realtime_manager.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/chats/presentation/conversation_screen.dart';
import 'package:vibra_app/features/live/live_activities.dart';

import '../chats/chat_list_test.dart' show FakeChats, chatItem;
import '../helpers.dart';
import '../match/match_test.dart' show FakeMatch, finishSearch, person;
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import '../chats/conversation_test.dart' show chatId, msg;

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

  testWidgets('streaks no longer go in the pill (it is for what is happening now)', (tester) async {
    final chats = FakeChats(
      chats: [chatItem(2, name: 'Omar', streak: _streak(4, left: const Duration(hours: 2)))],
    );
    final (host, c) = await open(tester, chats: chats);
    await away(tester, c, true);
    expect(host.shown, isEmpty);
  });

  testWidgets('leaving the app with a chat open puts that chat in the pill; coming back ends it', (tester) async {
    final chats = FakeChats();
    chats.messages[chatId] = [
      msg('1', 'Are you coming tonight?'),
      msg('2', 'Yes!', mine: true, state: 'read'),
      msg('3', 'Bring snacks'),
    ];
    final (host, c) = await open(tester, chats: chats);
    c.read(routerProvider).push('/chats/$chatId');
    await settle(tester);
    expect(host.shown, isEmpty); // nothing while the app is on screen

    await away(tester, c, true);
    final a = host.shown.single;
    expect(a.kind, LiveKind.chat);
    expect(a.title, 'Leela');
    expect(a.short, 'Leela');
    expect(a.body, 'Bring snacks');
    expect(a.chatId, chatId);
    expect(a.route, '/chats/$chatId');
    expect(a.messageId, '3'); // the heart reacts to their last message
    expect(a.lines, [
      {'t': 'Are you coming tonight?', 'm': false},
      {'t': 'Yes!', 'm': true},
      {'t': 'Bring snacks', 'm': false},
    ]);

    await away(tester, c, false);
    expect(host.ended, [LiveKind.chat]);

    // A chat that was closed before leaving: nothing.
    Navigator.of(tester.element(find.byType(ConversationScreen))).pop();
    await settle(tester);
    await away(tester, c, true);
    expect(host.shown, hasLength(1));
  });

  testWidgets('match search still running while away: "Looking for your match" in the pill', (tester) async {
    final (host, c) = await open(tester);
    c.read(liveMatchSearchingProvider.notifier).set(true);
    await away(tester, c, true);
    final a = host.shown.single;
    expect(a.kind, LiveKind.match);
    expect(a.searching, isTrue);
    expect(a.title, 'Looking for your match…');
    expect(a.openLabel, isNull);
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
    expect(a.searching, isFalse);
    expect(a.openLabel, 'Say hi');

    await away(tester, c, false);
    expect(host.ended, [LiveKind.match]);
    await tapKey(tester, 'match-close');
    await away(tester, c, true);
    expect(host.shown, hasLength(1)); // nothing new once Match is closed
  });
}
