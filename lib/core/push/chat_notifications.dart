// AN-03: message notifications the app draws itself (Android: the sender's face and name, the chat's
// recent messages, a conversation shortcut; iPhone: a communication notification from the extension).
// When a chat is read in the app, its notification goes (Android ConversationNotifications.kt,
// iPhone: delivered notifications of the chat's thread).
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChatNotifications {
  const ChatNotifications();
  static const _channel = MethodChannel('vibra/notify');

  Future<void> clear(String chatId) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('clearChat', {'chatId': chatId});
    } on MissingPluginException {
      // No native side (tests, desktop).
    } on PlatformException catch (e) {
      debugPrint('notify: clearChat failed: ${e.message}');
    }
  }
}

final chatNotificationsProvider = Provider<ChatNotifications>((_) => const ChatNotifications());
