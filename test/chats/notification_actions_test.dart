// Reply, ❤️ and Mark as read on a message notification (notification_actions.dart): what each sends,
// and that a reply without a connection waits in the outbox instead of being lost.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/db/app_database.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:vibra_app/features/chats/data/notification_actions.dart';

import '../helpers.dart';

const chatId = '22222222-2222-4222-8222-222222222222';

Map<String, Object?> sentMessage(String text, String clientId) => {
  'id': '41',
  'chatId': chatId,
  'senderId': testUser.id,
  'kind': 'text',
  'text': text,
  'clientId': clientId,
  'createdAt': '2026-12-13T10:00:00.000Z',
  'state': 'sent',
  'media': null,
  'replyTo': null,
  'reactions': <Object?>[],
  'voice': null,
};

/// A request's JSON body.
Map<String, Object?> bodyOf(RequestOptions o) =>
    (o.data is String ? jsonDecode(o.data as String) : o.data) as Map<String, Object?>;

void main() {
  late FakeAdapter server;
  late AppDatabase db;
  late SecureStore store;
  late ProviderContainer container;

  setUp(() async {
    db = memoryDb();
    store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'access-1', refreshToken: 'refresh-1'));
    await store.writeUser(testUser);
    server = FakeAdapter((o) {
      if (o.method == 'POST' && isPath(o, 'chats/$chatId/messages')) {
        final body = bodyOf(o);
        return FakeResponse(200, sentMessage(body['text']! as String, body['clientId']! as String));
      }
      if (o.method == 'PUT' && isPath(o, 'chats/$chatId/messages/40/reaction')) {
        return const FakeResponse(200, {'messageId': '40', 'reactions': <Object?>[]});
      }
      if (o.method == 'POST' && isPath(o, 'chats/$chatId/read')) return const FakeResponse(200, {'unreadCount': 0});
      return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'no'});
    });
    container = ProviderContainer(
      overrides: [
        envProvider.overrideWithValue(devEnv),
        databaseProvider.overrideWithValue(db),
        secureStoreProvider.overrideWithValue(store),
        httpAdapterProvider.overrideWithValue(server),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<NotificationActionResult> run(Map<String, Object?> job) =>
      runNotificationAction(container, NotificationAction.fromMap(job)!, now: DateTime.utc(2026, 12, 13, 10));

  test('Reply sends the text with a client ID and keeps it in the chat cache', () async {
    expect(await run({'action': 'reply', 'chatId': chatId, 'text': '  on my way  '}), NotificationActionResult.sent);
    final body = bodyOf(server.requests.single);
    expect(body['text'], 'on my way');
    expect((body['clientId']! as String).length, 32);
    final cached = await db.readMessages(testUser.id, chatId);
    expect((jsonDecode(cached.single.json) as Map)['text'], 'on my way');
  });

  test('Reply without a connection waits in the outbox, to go when Vibra opens', () async {
    server.offline = true;
    expect(await run({'action': 'reply', 'chatId': chatId, 'text': 'see you'}), NotificationActionResult.queued);
    final waiting = await db.outboxFor(testUser.id, chatId);
    expect(waiting.single.body, 'see you');
    // The same client ID as the try that failed: the server never keeps it twice.
    expect(waiting.single.clientId, bodyOf(server.requests.single)['clientId']);
  });

  test('a reply the server refuses for good is not queued', () async {
    server.handler = (_) => const FakeResponse(422, {'code': 'BLOCKED_WORDS', 'message': 'no'});
    expect(await run({'action': 'reply', 'chatId': chatId, 'text': 'bad'}), NotificationActionResult.failed);
    expect(await db.outboxFor(testUser.id, chatId), isEmpty);
  });

  test('❤️ reacts to the message in the notification; Mark as read reads the chat', () async {
    expect(await run({'action': 'react', 'chatId': chatId, 'messageId': '40'}), NotificationActionResult.done);
    expect(bodyOf(server.requests.last)['emoji'], '❤️');
    expect(await run({'action': 'read', 'chatId': chatId}), NotificationActionResult.done);
    expect(server.requests.last.path, endsWith('chats/$chatId/read'));
  });

  test('signed out: nothing is sent', () async {
    await store.clearTokens();
    expect(await run({'action': 'reply', 'chatId': chatId, 'text': 'hi'}), NotificationActionResult.failed);
    expect(server.requests, isEmpty);
  });

  test('a job that is not one of the buttons is ignored', () {
    expect(NotificationAction.fromMap({'action': 'call', 'chatId': chatId}), isNull);
    expect(NotificationAction.fromMap({'action': 'reply'}), isNull);
  });
}
