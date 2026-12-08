// Starts Firebase once, for whichever part needs it first: push (FCM) or sign-in (Firebase
// Authentication). The options come from Env.app.firebase (no google-services files in the build).
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../env.dart';

Future<void>? _starting;

/// Initialises the default Firebase app with [env]; later calls wait for the same start.
Future<void> ensureFirebase(FirebaseEnv env) => _starting ??= _start(env);

Future<void> _start(FirebaseEnv e) async {
  if (Firebase.apps.isNotEmpty) return;
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: ios ? e.iosApiKey : e.androidApiKey,
      appId: ios ? e.iosAppId : e.androidAppId,
      messagingSenderId: e.senderId,
      projectId: e.projectId,
      storageBucket: e.storageBucket,
      iosBundleId: ios ? e.iosBundleId : null,
    ),
  );
}
