import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/env.dart';
import 'core/firebase/telemetry.dart';
import 'core/providers.dart';
import 'core/sound/vibra_sound.dart';
import 'notification_action_main.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The app's icons are Google's Material Icons (Apache 2.0): their licence on the licences page.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Material Icons'], await rootBundle.loadString('assets/licenses/material-icons.txt'));
  });
  // Quiet UI sounds (they mix with music and follow the silent switch): loaded once the app is up, so
  // they don't compete with opening it (a sound played before then waits for them).
  WidgetsBinding.instance.addPostFrameCallback((_) => Timer(const Duration(seconds: 2), () => unawaited(VibraSound.init())));
  const env = Env.app;
  // Crashlytics and Analytics (release builds): handlers now, Firebase once the first frame is up.
  Telemetry.installErrorHandlers();
  WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(Telemetry.start(env.firebase)));
  void run() => runApp(ProviderScope(overrides: [envProvider.overrideWithValue(env)], child: const VibraApp()));

  if (env.sentryDsn.isEmpty) return run();
  await SentryFlutter.init((options) {
    options.dsn = env.sentryDsn;
    options.environment = env.isDev ? 'debug' : 'release';
    // Never send user data, headers or bodies.
    options.sendDefaultPii = false;
    options.tracesSampleRate = 0;
  }, appRunner: run);
}

// [
// {
// "relation": ["delegate_permission/common.handle_all_urls"],
// "target": {
// "namespace": "android_app",
// "package_name": "com.vibra.social",
// "sha256_cert_fingerprints":
// ["2A:2A:03:AE:D8:60:7A:1D:BC:27:32:71:83:EA:40:A5:5F:60:C0:51:E2:B6:A9:89:75:C1:6A:03:F7:05:FD:16"]
// }
// }
// ]

/// The phone starts this instead of [main] for a button on a message notification (Reply, heart, Mark as
/// read): a small engine that runs the one job and ends (notification_action_main.dart).
@pragma('vm:entry-point')
Future<void> notificationActionMain() => runNotificationActionJob();
