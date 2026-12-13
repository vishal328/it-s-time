// C-03: S11 and S12 against a fake chat server. Done when: the list opens offline from the cache and
// updates live when a message arrives.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/db/app_database.dart';
import 'package:vibra_app/core/ui/vibra_tab_bar.dart';
import 'package:vibra_app/features/chats/presentation/requests_screen.dart';
import 'package:vibra_app/features/chats/presentation/conversation_screen.dart';
import 'package:vibra_app/features/chats/presentation/streak_badge.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

const _avatar = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};
String uid(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Map<String, Object?> chatItem(
  int n, {
  String name = 'Leela',
  String? text = 'Hi there',
  bool mine = false,
  String kind = 'text',
  int unread = 0,
  bool pinned = false,
  String status = 'active',
  String at = '2026-12-01T09:00:00.000Z',
  int? soul,
  Map<String, Object?>? streak,
}) => {
  'id': uid(100 + n),
  'status': status,
  'startedBy': testUser.id,
  'other': {'id': uid(200 + n), 'handle': name.toLowerCase(), 'displayName': name, 'verified': false, 'flag': '🇮🇳', 'avatar': _avatar},
  'lastMessage': text == null
      ? null
      : {
          'id': '$n',
          'chatId': uid(100 + n),
          'senderId': mine ? testUser.id : uid(200 + n),
          'kind': kind,
          'text': kind == 'text' ? text : null,
          'clientId': null,
          'createdAt': at,
          'state': mine ? 'delivered' : null,
          'media': kind == 'image' ? {'id': 'm$n', 'url': 'https://r2.test/m$n.webp', 'urlExpiresAt': null} : null,
          'replyTo': null,
          'reactions': <Object?>[],
          'voice': null,
        },
  'unreadCount': unread,
  'pinned': pinned,
  'mutedUntil': null,
  'soulmateLetters': soul,
  'streak': streak,
};

Map<String, Object?> requestItem(int n, {String name = 'Omar', String message = 'Hi! Can we be friends? 😊'}) => {
  'id': uid(300 + n),
  'from': {
    'id': uid(400 + n),
    'handle': name.toLowerCase(),
    'displayName': name,
    'verified': false,
    'flag': '🇯🇵',
    'avatar': _avatar,
    'age': 27,
  },
  'message': message,
  'createdAt': '2026-12-01T08:00:00.000Z',
  'expiresAt': '2026-12-31T08:00:00.000Z',
};

class FakeChats {
  FakeChats({List<Map<String, Object?>>? chats, List<Map<String, Object?>>? requests})
    : chats = chats ?? [chatItem(1)],
      requests = requests ?? [];
  List<Map<String, Object?>> chats;
  List<Map<String, Object?>> requests;
  bool offline = false;
  final calls = <String>[];

  /// C-04: messages per chat (oldest first), what each chat's detail says, and what was sent.
  final messages = <String, List<Map<String, Object?>>>{};
  final details = <String, Map<String, Object?>>{};
  final sent = <String>[];
  int _seq = 1000;

  /// Sends reach the server but the answer is lost (the app must retry without duplicating).
  bool loseAnswers = false;

  /// E-09: the SOULMATE sheet per chat (GET /chats/{id}/soulmate) and the offsets asked for.
  final soul = <String, Map<String, Object?>>{};
  final soulOffsets = <Object?>[];

  static Map<String, Object?> soulState(String chatId, {int letters = 2, bool canConfirm = false, bool show = true}) => {
    'chatId': chatId,
    'letters': letters,
    'show': show,
    'milestones': [
      for (final (i, l) in [
        'Both accept the chat',
        'Both reply on separate days',
        'Chat continues for 3 days',
        'Discover a shared tag',
        'Send appreciation',
        'Answer a connection prompt',
        'Both confirm to continue',
        'Final milestone 💞',
      ].indexed)
        {'key': 'k$i', 'letter': 'SOULMATE'[i], 'label': l, 'done': i < letters},
    ],
    'prompt': letters < 8 ? {'id': uid(900), 'text': 'What made you smile today?'} : null,
    'confirmedByMe': false,
    'confirmedByThem': false,
    'canConfirm': canConfirm,
  };

  Map<String, Object?> detailOf(String id) =>
      details[id] ??
      {
        'id': id,
        'status': 'active',
        'startedBy': testUser.id,
        'other': {'id': uid(201), 'handle': 'leela', 'displayName': 'Leela', 'verified': false, 'flag': '🇮🇳', 'avatar': _avatar},
        'pinned': false,
        'mutedUntil': null,
        'canSend': true,
        'waitingFor': null,
        'commonTagIds': <int>[],
        'soulmateLetters': null,
        'streak': null,
      };

  FakeResponse call(RequestOptions o) {
    if (offline) throw DioException.connectionError(requestOptions: o, reason: 'offline');
    final q = o.queryParameters['q'];
    calls.add('${o.method} ${o.path.replaceFirst(RegExp('^.*/api/v1'), '')}${q != null ? ' q=$q' : ''}');
    final reaction = RegExp(r'/chats/([^/]+)/messages/(\d+)/reaction$').firstMatch(o.path);
    if (reaction != null) {
      final list = messages[reaction.group(1)!] ?? [];
      final m = list.firstWhere((x) => x['id'] == reaction.group(2));
      final mine = [
        for (final r in (m['reactions'] as List? ?? const []))
          if ((r as Map)['userId'] != testUser.id) r,
      ];
      if (o.method == 'PUT') {
        final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
        mine.add({'emoji': body['emoji'], 'userId': testUser.id});
      }
      m['reactions'] = mine;
      return FakeResponse(200, {'messageId': reaction.group(2), 'reactions': mine});
    }
    final soulPath = RegExp(r'/chats/([^/]+)/soulmate(/confirm)?$').firstMatch(o.path);
    if (soulPath != null) {
      final id = soulPath.group(1)!;
      final s = soul[id] ?? soulState(id);
      if (soulPath.group(2) != null) {
        s['confirmedByMe'] = true;
        s['canConfirm'] = false;
      } else {
        soulOffsets.add(o.queryParameters['offset']);
      }
      return FakeResponse(200, s);
    }
    if (o.path.endsWith('/me/soulmate')) {
      final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
      return FakeResponse(200, {'show': body['show']});
    }
    final unsend = RegExp(r'/chats/([^/]+)/messages/(\d+)/unsend$').firstMatch(o.path);
    if (unsend != null && o.method == 'POST') {
      final m = messages[unsend.group(1)!]?.where((x) => x['id'] == unsend.group(2)).firstOrNull;
      if (m == null) return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'No such message'});
      m.addAll({'text': null, 'media': null, 'voice': null, 'replyTo': null, 'reactions': <Object?>[], 'unsent': true});
      return const FakeResponse(204);
    }
    final hide = RegExp(r'/chats/([^/]+)/messages/(\d+)$').firstMatch(o.path);
    if (hide != null && o.method == 'DELETE') {
      messages[hide.group(1)!]?.removeWhere((x) => x['id'] == hide.group(2));
      return const FakeResponse(204);
    }
    final conv = RegExp(r'/chats/([^/]+)(/messages|/read)?$').firstMatch(o.path);
    if (conv != null) {
      final id = conv.group(1)!;
      final list = messages.putIfAbsent(id, () => []);
      switch ((o.method, conv.group(2))) {
        case ('GET', null):
          return FakeResponse(200, detailOf(id));
        case ('PATCH', null):
          final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
          if (body['cleared'] == true) list.clear();
          return const FakeResponse(204);
        case ('GET', '/messages'):
          return FakeResponse(200, {'items': list.reversed.toList(), 'nextCursor': null});
        case ('POST', '/read'):
          return const FakeResponse(200, {'unreadCount': 0});
        case ('POST', '/messages'):
          final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
          final text = body['promptId'] != null ? 'What made you smile today?' : body['text'] as String?;
          final mediaId = (body['mediaId'] ?? (body['voice'] as Map?)?['mediaId']) as String?;
          if (text != null && text.contains('scamword')) {
            return const FakeResponse(422, {'code': 'BLOCKED_WORDS', 'message': 'not allowed'});
          }
          if (mediaId == 'blocked-photo') {
            return const FakeResponse(422, {
              'code': 'IMAGE_REJECTED',
              'message': 'breaks the rules',
              'details': {'reason': 'nudity'},
            });
          }
          final existing = list.where((m) => m['clientId'] == body['clientId']).firstOrNull;
          final m =
              existing ??
              {
                'id': '${++_seq}',
                'chatId': id,
                'senderId': testUser.id,
                'kind': body['voice'] != null
                    ? 'voice'
                    : mediaId != null
                    ? 'image'
                    : 'text',
                'text': text,
                'clientId': body['clientId'],
                'createdAt': '2026-12-01T09:00:00.000Z',
                'state': 'sent',
                'media': mediaId == null ? null : {'id': mediaId, 'url': 'https://r2.test/$mediaId.webp', 'urlExpiresAt': null},
                'replyTo': body['replyToId'] == null
                    ? null
                    : {'id': body['replyToId'], 'senderId': uid(201), 'text': 'quoted', 'kind': 'text'},
                'reactions': <Object?>[],
                'voice': body['voice'] == null
                    ? null
                    : {'durationMs': (body['voice'] as Map)['durationMs'], 'waveform': (body['voice'] as Map)['waveform']},
              };
          if (existing == null) {
            list.add(m);
            sent.add(text ?? (body['voice'] != null ? 'voice:$mediaId' : 'photo:$mediaId'));
          }
          if (loseAnswers) throw DioException.connectionError(requestOptions: o, reason: 'lost');
          return FakeResponse(200, m);
      }
    }
    if (o.path.endsWith('/requests') && o.method == 'GET') return FakeResponse(200, {'items': requests, 'nextCursor': null});
    final answer = RegExp(r'/requests/([^/]+)/(accept|decline)$').firstMatch(o.path);
    if (answer != null) {
      final id = answer.group(1)!;
      requests = requests.where((r) => r['id'] != id).toList();
      if (answer.group(2) == 'decline') return const FakeResponse(204);
      chats = [chatItem(9, name: 'Omar', text: 'Hi! Can we be friends? 😊'), ...chats];
      return FakeResponse(200, {
        'id': id,
        'status': 'active',
        'startedBy': uid(409),
        'expiresAt': null,
        'other': {'id': uid(409), 'handle': 'omar', 'displayName': 'Omar', 'verified': false, 'flag': '🇯🇵', 'avatar': _avatar},
      });
    }
    if (o.path.endsWith('/chats')) {
      final list = q is String ? chats.where((c) => jsonEncode(c).toLowerCase().contains(q.toLowerCase())).toList() : chats;
      return FakeResponse(200, {'items': list, 'nextCursor': null});
    }
    return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'x'});
  }
}

Future<({FakeChats server, dynamic app})> openChats(WidgetTester tester, {FakeChats? server, AppDatabase? db}) async {
  final s = server ?? FakeChats();
  final app = await pumpVibraApp(tester, server: FakeProfile().call, chats: s.call, db: db);
  await settle(tester);
  await tester.tap(find.bySemanticsLabel('Chat'));
  await settle(tester);
  return (server: s, app: app);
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

  testWidgets('S11: rows with pin, "You:", photo, unread badges; pinned first; "N unread" and the tab badge', (tester) async {
    final server = FakeChats(
      chats: [
        chatItem(1, name: 'Leela', text: 'see you!', pinned: true),
        chatItem(2, name: 'Omar', text: 'haha nice 😄', unread: 2),
        chatItem(3, name: 'Zara', mine: true, text: 'Where are you from?'),
        chatItem(4, name: 'Kai', kind: 'image', unread: 1),
      ],
      requests: [requestItem(1)],
    );
    await openChats(tester, server: server);
    expect(find.text('Chats'), findsOneWidget);
    // 2 unread chats + 1 request.
    expect(find.text('3 unread'), findsOneWidget);
    expect(find.byKey(const Key('chat-pinned')), findsOneWidget);
    expect(find.text('You: Where are you from?'), findsOneWidget);
    expect(find.textContaining('Photo'), findsOneWidget);
    expect(find.byKey(Key('chat-unread-${uid(102)}')), findsOneWidget);
    final leela = tester.getTopLeft(find.text('Leela')).dy;
    expect(leela, lessThan(tester.getTopLeft(find.text('Omar')).dy));
    // The Chat tab badge.
    expect(find.descendant(of: find.byType(VibraTabBar), matching: find.text('3')), findsOneWidget);
    // Unread chip: only chats with something unread.
    await tapKey(tester, 'chats-unread');
    expect(find.text('Leela'), findsNothing);
    expect(find.text('Omar'), findsOneWidget);
    expect(find.text('Kai'), findsOneWidget);
  });

  testWidgets('opens offline from the Drift cache', (tester) async {
    final db = memoryDb();
    await db.replaceChats(testUser.id, [
      CachedChatsCompanion.insert(
        owner: testUser.id,
        id: uid(101),
        json: jsonEncode(chatItem(1, name: 'Cached Leela', text: 'from last time')),
        pinned: false,
        sortAt: DateTime.utc(2026, 12, 1, 9),
        unread: 0,
      ),
    ]);
    final server = FakeChats()..offline = true;
    await openChats(tester, server: server, db: db);
    expect(find.text('Cached Leela'), findsOneWidget);
    expect(find.text('from last time'), findsOneWidget);
  });

  testWidgets('a cached row from an older version (no media field) is skipped, not a crash', (tester) async {
    final db = memoryDb();
    final old = chatItem(1, name: 'Old Row');
    (old['lastMessage']! as Map).remove('media');
    await db.replaceChats(testUser.id, [
      CachedChatsCompanion.insert(
        owner: testUser.id,
        id: uid(101),
        json: jsonEncode(old),
        pinned: false,
        sortAt: DateTime.utc(2026, 12, 1),
        unread: 0,
      ),
    ]);
    await openChats(
      tester,
      server: FakeChats(chats: [chatItem(2, name: 'Fresh Row')]),
      db: db,
    );
    expect(find.text('Old Row'), findsNothing);
    expect(find.text('Fresh Row'), findsOneWidget);
  });

  testWidgets('a new message updates the list live (message.new)', (tester) async {
    final r = await openChats(tester);
    expect(find.text('Hi there'), findsOneWidget);
    r.server.chats = [chatItem(1, text: 'A brand new message', unread: 1, at: '2026-12-01T10:00:00.000Z')];
    final before = r.server.calls.where((c) => c == 'GET /chats').length;
    r.app.realtime.current!.push('message.new', {'chatId': uid(101), 'id': '2'});
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.text('A brand new message'), findsOneWidget);
    expect(find.byKey(Key('chat-unread-${uid(101)}')), findsOneWidget);
    expect(r.server.calls.where((c) => c == 'GET /chats').length, before + 1);
  });

  testWidgets('search asks the server', (tester) async {
    final server = FakeChats(
      chats: [
        chatItem(1, name: 'Leela', text: 'ramen?'),
        chatItem(2, name: 'Omar', text: 'hi'),
      ],
    );
    await openChats(tester, server: server);
    await tester.enterText(find.descendant(of: find.byKey(const Key('chat-search')), matching: find.byType(TextField)), 'ramen');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(server.calls, contains('GET /chats q=ramen'));
    expect(find.text('Leela'), findsOneWidget);
    expect(find.text('Omar'), findsNothing);
  });

  testWidgets('requests: the banner opens S12; Accept moves it to the list, Decline removes it', (tester) async {
    final server = FakeChats(
      requests: [
        requestItem(1),
        requestItem(2, name: 'Zara', message: 'hello'),
      ],
    );
    await openChats(tester, server: server);
    expect(find.text('2 message requests'), findsOneWidget);
    await tapKey(tester, 'requests-banner');
    expect(find.byType(RequestsScreen), findsOneWidget);
    expect(find.text("They won't know you've seen it until you accept."), findsOneWidget);
    expect(find.text('🇯🇵 Omar, 27'), findsOneWidget);
    expect(find.text('"Hi! Can we be friends? 😊"'), findsOneWidget);

    await tapKey(tester, 'request-accept-${uid(301)}');
    expect(find.text('Request accepted'), findsOneWidget);
    expect(server.calls, contains('POST /requests/${uid(301)}/accept'));
    // Accepting opens the chat; back to the requests.
    expect(find.byType(ConversationScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    Navigator.of(tester.element(find.byType(ConversationScreen))).pop();
    await settle(tester);
    expect(find.text('🇯🇵 Omar, 27'), findsNothing);

    await tapKey(tester, 'request-decline-${uid(302)}');
    expect(server.calls, contains('POST /requests/${uid(302)}/decline'));
    expect(find.text('No requests'), findsWidgets);
    Navigator.of(tester.element(find.byType(RequestsScreen))).pop();
    await settle(tester);
    expect(find.text('Omar'), findsOneWidget); // the accepted chat is in the list now
    expect(find.byKey(const Key('requests-banner')), findsNothing);
  });

  testWidgets('no chats: the empty state; a row opens the person', (tester) async {
    await openChats(tester, server: FakeChats(chats: []));
    expect(find.text('No chats here'), findsWidgets);
  });

  testWidgets('R-04: a streak shows a flame with its days on the row and in the conversation header', (tester) async {
    final server = FakeChats(
      chats: [
        chatItem(1, streak: {'days': 5, 'atRisk': false, 'endsAt': null}),
        chatItem(2, name: 'Omar', streak: {'days': 3, 'atRisk': true, 'endsAt': null}),
        chatItem(3, name: 'Zoya'),
      ],
    );
    server.details[uid(101)] = {
      ...server.detailOf(uid(101)),
      'streak': {'days': 5, 'atRisk': false, 'endsAt': null},
    };
    await openChats(tester, server: server);
    final five = tester.widget<StreakBadge>(find.byKey(Key('streak-${uid(101)}')));
    expect((five.days, five.atRisk), (5, false));
    final three = tester.widget<StreakBadge>(find.byKey(Key('streak-${uid(102)}')));
    expect((three.days, three.atRisk), (3, true));
    // The row reads it out with the rest of the row.
    expect(find.bySemanticsLabel(RegExp('3-day streak. Write today to keep it.')), findsOneWidget);
    expect(find.byKey(Key('streak-${uid(103)}')), findsNothing);

    await tapKey(tester, 'chat-row-${uid(101)}');
    expect(find.byKey(const Key('conversation-streak')), findsOneWidget);
    Navigator.of(tester.element(find.byType(ConversationScreen))).pop();
    await settle(tester);
  });

  testWidgets('a row opens the conversation', (tester) async {
    await openChats(tester);
    await tapKey(tester, 'chat-row-${uid(101)}');
    expect(find.byType(ConversationScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(ConversationScreen))).pop();
    await settle(tester);
  });
}
