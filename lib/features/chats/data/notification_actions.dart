// The buttons on a message notification: Reply, heart and Mark as read (the server adds them to a chat
// message push while the notificationActions flag is on). The phone runs them in a small background
// copy of the app (lib/notification_action_main.dart), with the same login and API client as the app.
//
// A reply carries a client ID, so a retry never sends it twice. With no connection (or a server error)
// it goes into the outbox and is sent the next time Vibra opens, as if it was typed there.
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/db/app_database.dart';
import '../../../core/providers.dart';
import 'outbox.dart';

/// The heart button's reaction (content sent to the server, not UI).
// emoji-ok: the reaction itself
const notificationReaction = '❤️';

enum NotificationActionKind { reply, react, read }

class NotificationAction {
  const NotificationAction({required this.kind, required this.chatId, this.messageId, this.text});

  /// From the phone: {action: reply|react|read, chatId, messageId?, text?}; null when it isn't one.
  static NotificationAction? fromMap(Map<Object?, Object?> m) {
    final kind = NotificationActionKind.values.where((k) => k.name == m['action']).firstOrNull;
    final chatId = m['chatId'];
    if (kind == null || chatId is! String || chatId.isEmpty) return null;
    return NotificationAction(kind: kind, chatId: chatId, messageId: m['messageId'] as String?, text: m['text'] as String?);
  }

  final NotificationActionKind kind;
  final String chatId;
  final String? messageId;
  final String? text;
}

/// What happened: the phone updates the notification from it.
enum NotificationActionResult {
  /// The reply is in the chat.
  sent,

  /// No connection: the reply waits in the outbox until Vibra opens.
  queued,

  /// The reaction or the read went through.
  done,

  /// Refused for good (signed out, blocked words, the chat is gone…): open the chat.
  failed,
}

/// Runs [action] with the app's providers in [container].
Future<NotificationActionResult> runNotificationAction(ProviderContainer container, NotificationAction action, {DateTime? now}) async {
  final user = await container.read(secureStoreProvider).readUser();
  if (user == null || await container.read(secureStoreProvider).readTokens() == null) return NotificationActionResult.failed;
  final chats = container.read(apiProvider).chats;
  final db = container.read(databaseProvider);
  switch (action.kind) {
    case NotificationActionKind.reply:
      final text = action.text?.trim() ?? '';
      if (text.isEmpty) return NotificationActionResult.failed;
      final clientId = newClientId();
      try {
        final res = await chats.sendChatMessage(id: action.chatId, body: SendMessageBody(text: text, clientId: clientId));
        await db.upsertMessages([cachedMessage(user.id, res.data!)]);
        return NotificationActionResult.sent;
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status != null && status < 500 && status != 408 && status != 429 && status != 401) {
          return NotificationActionResult.failed;
        }
        // The outbox sends it (same client ID: no double if the server did get it) when Vibra opens.
        final at = (now ?? DateTime.now()).toUtc();
        await db.addOutbox(
          OutboxCompanion.insert(
            owner: user.id,
            clientId: clientId,
            chatId: action.chatId,
            body: text,
            createdAt: at,
            ordinal: at.microsecondsSinceEpoch,
          ),
        );
        return NotificationActionResult.queued;
      }
    case NotificationActionKind.react:
      final messageId = action.messageId;
      if (messageId == null) return NotificationActionResult.failed;
      try {
        await chats.reactToMessage(id: action.chatId, messageId: messageId, body: const ReactionBody(emoji: notificationReaction));
        return NotificationActionResult.done;
      } on DioException catch (e) {
        return _failed(e);
      }
    case NotificationActionKind.read:
      try {
        await chats.readChat(id: action.chatId, body: const ReadChatBody());
        return NotificationActionResult.done;
      } on DioException catch (e) {
        return _failed(e);
      }
  }
}

NotificationActionResult _failed(DioException e) {
  final code = ApiException.from(e).code;
  // Only the log says why: the notification just stays (tap opens the chat).
  debugPrint('notification action failed: $code');
  return NotificationActionResult.failed;
}
