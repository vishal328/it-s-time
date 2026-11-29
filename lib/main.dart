import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/env.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = Env.fromEnvironment();
  void run() => runApp(ProviderScope(overrides: [envProvider.overrideWithValue(env)], child: const VibraApp()));

  if (env.sentryDsn.isEmpty) return run();
  await SentryFlutter.init(
    (options) {
      options.dsn = env.sentryDsn;
      options.environment = env.flavor.name;
      // Never send user data, headers or bodies.
      options.sendDefaultPii = false;
      options.tracesSampleRate = 0;
    },
    appRunner: run,
  );
}
