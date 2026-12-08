// AN-03: message pushes the app draws itself arrive as data, so their title and body come from the
// data; a chat read in the app takes its notification off the phone.
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/push/chat_notifications.dart';
import 'package:vibra_app/core/push/push_backend.dart';

import '../chats/chat_list_test.dart' show FakeChats;
import '../chats/conversation_test.dart' show chatId, msg;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile;

import 'package:vibra_app/core/router/router.dart';

class FakeChatNotifications implements ChatNotifications {
  final cleared = <String>[];

  @override
  Future<void> clear(String chatId) async => cleared.add(chatId);
}

void main() {
  test('a data message push still has its title and body (the in-app toast shows them)', () {
    final m = PushMessage.fromRemote(
      const RemoteMessage(data: {'type': 'chat.message', 'title': 'Asha', 'body': 'see you at 8', 'route': '/chats/1'}),
    );
    expect((m.title, m.body, m.route), ('Asha', 'see you at 8', '/chats/1'));
    final n = PushMessage.fromRemote(
      const RemoteMessage(
        notification: RemoteNotification(title: 'Like', body: 'Omar liked your post'),
        data: {'title': 'x'},
      ),
    );
    expect((n.title, n.body), ('Like', 'Omar liked your post')); // a ready-made notification wins
  });

  testWidgets('reading a chat in the app clears its notification', (tester) async {
    final notifications = FakeChatNotifications();
    final server = FakeChats();
    server.messages[chatId] = [msg('1', 'Hi Aarav!')];
    final app = await pumpVibraApp(
      tester,
      server: FakeProfile().call,
      chats: server.call,
      overrides: [chatNotificationsProvider.overrideWithValue(notifications)],
    );
    await settle(tester);
    app.container.read(routerProvider).push('/chats/$chatId');
    await settle(tester);
    expect(server.calls, contains('POST /chats/$chatId/read'));
    expect(notifications.cleared, [chatId]);
  });
}
