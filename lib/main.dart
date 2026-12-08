import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/env.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const env = Env.app;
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
