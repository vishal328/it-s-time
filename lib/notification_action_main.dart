// What the phone runs when someone presses Reply, heart or Mark as read on a message notification
// (Android NotificationActions.kt, iPhone NotificationActions.swift), through notificationActionMain
// in main.dart (an entry point must be in the main library, or the build leaves it out). It asks the
// phone for the job, runs it with the app's providers (features/chats/data/notification_actions.dart)
// and reports the result, then the phone ends it.
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/env.dart';
import 'core/providers.dart';
import 'features/chats/data/notification_actions.dart';

const notificationActionChannel = MethodChannel('vibra/notification_action');

Future<void> runNotificationActionJob() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer(overrides: [envProvider.overrideWithValue(Env.app)]);
  var result = NotificationActionResult.failed;
  try {
    final job = await notificationActionChannel.invokeMapMethod<Object?, Object?>('job');
    final action = job == null ? null : NotificationAction.fromMap(job);
    if (action != null) result = await runNotificationAction(container, action);
  } catch (e) {
    debugPrint('notification action: $e');
  } finally {
    await notificationActionChannel.invokeMethod<void>('done', {'result': result.name});
    container.dispose();
  }
}
