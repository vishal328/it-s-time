// G-01: S32 Match from Discover. Both modes ask the server with the Discover filters; the card shows
// the person and the tags you share; Skip asks again; Chat now starts a chat (C-01 rules); nobody,
// and the daily limit, have their own screens.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/features/chats/presentation/conversation_screen.dart';
import 'package:vibra_app/features/match/match_screen.dart';

import '../chats/chat_list_test.dart' show FakeChats, uid;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

const _avatar = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};

Map<String, Object?> person(int n, String name, {List<Map<String, Object?>> tags = const []}) => {
  'id': uid(500 + n),
  'handle': name.toLowerCase(),
  'displayName': name,
  'verified': false,
  'age': 24,
  'gender': 'woman',
  'country': {'code': 'IN', 'name': 'India', 'flag': '🇮🇳'},
  'city': 'Pune',
  'bio': 'Chai and long walks',
  'vibe': {'key': 'deep-talks', 'emoji': '🌙', 'label': 'Deep Talks'},
  'avatar': _avatar,
  'online': true,
  'commonTagCount': tags.where((t) => t['common'] == true).length,
  'isNew': false,
  'tags': tags,
};

class FakeMatch {
  final queue = <Object?>[]; // a person map, null (nobody), or an error code
  final bodies = <Map<String, Object?>>[];
  final paths = <String>[];

  FakeResponse call(RequestOptions o) {
    paths.add(o.path.replaceFirst(RegExp('^.*/api/v1'), ''));
    bodies.add(((o.data is String ? jsonDecode(o.data as String) : o.data) as Map?)?.cast<String, Object?>() ?? {});
    final next = queue.isEmpty ? null : queue.removeAt(0);
    if (next is String) return FakeResponse(429, {'code': next, 'message': 'limit'});
    return FakeResponse(200, {'person': next});
  }
}

Future<({FakeMatch match, FakeChats chats})> openDiscover(WidgetTester tester, FakeMatch match, {FakeChats? chats}) async {
  final c = chats ?? FakeChats();
  final profile = FakeProfile();
  await pumpVibraApp(
    tester,
    server: (o) => o.path.contains('/match/') ? match.call(o) : profile.call(o),
    chats: (o) {
      if (o.path.endsWith('/chats') && o.method == 'POST') {
        final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
        return FakeResponse(200, {
          'outcome': 'request',
          'reason': null,
          'chat': {
            'id': uid(101),
            'status': 'request',
            'startedBy': testUser.id,
            'expiresAt': null,
            'other': {'id': body['userId'], 'handle': 'x', 'displayName': 'X', 'verified': false, 'flag': null, 'avatar': _avatar},
          },
        });
      }
      return c.call(o);
    },
  );
  await settle(tester);
  return (match: match, chats: c);
}

Future<void> finishSearch(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await settle(tester);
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

  testWidgets('Vibe Match from Discover: searching, then the match card; Skip asks again', (tester) async {
    final match = FakeMatch()
      ..queue.addAll([
        person(
          1,
          'Leela',
          tags: [
            {'id': 10, 'label': 'Pop', 'common': true},
            {'id': 11, 'label': 'Rock', 'common': false},
          ],
        ),
        person(2, 'Mia'),
      ]);
    await openDiscover(tester, match);
    await tapKey(tester, 'discover-vibe-match');
    expect(find.byType(MatchScreen), findsOneWidget);
    expect(find.byKey(const Key('match-searching')), findsOneWidget);
    expect(find.text('Finding someone to vibe with…'), findsOneWidget);
    await finishSearch(tester);
    expect(find.textContaining("It's a match!"), findsOneWidget);
    expect(find.text('Leela, 24'), findsOneWidget);
    expect(find.textContaining('1 tag in common'), findsOneWidget);
    expect(find.text('Pop'), findsOneWidget);
    expect(match.paths, ['/match/vibe']);
    await tapKey(tester, 'match-skip');
    await finishSearch(tester);
    expect(find.text('Mia, 24'), findsOneWidget);
    expect(match.paths, ['/match/vibe', '/match/vibe']);
  });

  testWidgets('Tag Match sends the Discover filters; Chat now starts a chat and opens it', (tester) async {
    final match = FakeMatch()..queue.add(person(1, 'Leela'));
    final db = memoryDb();
    await db.writeSetting('discover.filters.${testUser.id}', '{"genders":["woman"],"maxAge":30}');
    final profile = FakeProfile();
    await pumpVibraApp(tester, server: (o) => o.path.contains('/match/') ? match.call(o) : profile.call(o), db: db);
    await settle(tester);
    await tapKey(tester, 'discover-tag-match');
    expect(find.text('Finding people who share your tags…'), findsOneWidget);
    expect(find.text('Using your Discover filters'), findsOneWidget);
    await finishSearch(tester);
    expect(match.paths, ['/match/tags']);
    expect(match.bodies.single, {
      'genders': ['woman'],
      'maxAge': 30,
    });
    expect(find.text('Say hi and find out what you share'), findsOneWidget);
  });

  testWidgets('Chat now opens the chat (C-01: a request)', (tester) async {
    final match = FakeMatch()..queue.add(person(1, 'Leela'));
    await openDiscover(tester, match);
    await tapKey(tester, 'discover-vibe-match');
    await finishSearch(tester);
    await tapKey(tester, 'match-chat');
    expect(find.byType(ConversationScreen), findsOneWidget);
  });

  testWidgets('nobody online fits: the match-none state; the daily limit says so', (tester) async {
    final match = FakeMatch()..queue.addAll([null, 'MATCH_LIMIT']);
    await openDiscover(tester, match);
    await tapKey(tester, 'discover-vibe-match');
    await finishSearch(tester);
    expect(find.text('No one available right now'), findsOneWidget);
    await tapKey(tester, 'match-again');
    await finishSearch(tester);
    expect(find.text("That's all the matches for today. Come back tomorrow."), findsOneWidget);
    expect(find.byKey(const Key('match-again')), findsNothing);
    await tapKey(tester, 'match-close');
    expect(find.byType(MatchScreen), findsNothing);
  });

  testWidgets('nobody fits: Change filters closes the match and opens the Discover filters', (tester) async {
    final match = FakeMatch()..queue.add(null);
    await openDiscover(tester, match);
    await tapKey(tester, 'discover-vibe-match');
    await finishSearch(tester);
    expect(find.text('No one available right now'), findsOneWidget);
    await tapKey(tester, 'match-filters');
    await settle(tester);
    expect(find.byType(MatchScreen), findsNothing);
    expect(find.byKey(const Key('filter-everyone')), findsOneWidget);
  });
}
