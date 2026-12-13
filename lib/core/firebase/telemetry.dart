// Crash reports (Firebase Crashlytics) and usage analytics (Google Analytics for Firebase) in the Firebase
// console. Release and profile builds only: collection is off in the native config (AndroidManifest.xml,
// Info.plist) and switched on here, so debug builds send nothing. Firebase starts after the first frame
// (opening the app doesn't wait for it); an error before then goes to the console as usual.
// No advertising ID: Analytics runs without it on both platforms (manifest, Podfile).
import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../env.dart';
import 'firebase_app.dart';

class Telemetry {
  Telemetry._();

  static bool _on = false;
  static String _screen = '';

  /// Whether reports and analytics are being sent (release builds, once Firebase is up).
  static bool get on => _on;

  /// Hooks Flutter's error handlers to Crashlytics (they forward only once [start] has finished).
  static void installErrorHandlers() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      if (_on) unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(details));
    };
    final previousAsync = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (error, stack) {
      // Uncaught async errors don't close the app: non-fatal reports.
      if (_on) unawaited(FirebaseCrashlytics.instance.recordError(error, stack));
      return previousAsync?.call(error, stack) ?? _on;
    };
  }

  /// Starts Firebase and turns collection on. Does nothing in debug builds or without Firebase.
  static Future<void> start(FirebaseEnv? env) async {
    if (env == null || kIsWeb || kDebugMode) return;
    try {
      await ensureFirebase(env);
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
      _on = true;
      // The screen that was already open while Firebase was starting.
      if (_screen.isNotEmpty) _log(_screen);
    } catch (e) {
      debugPrint('telemetry: start failed: $e');
    }
  }

  /// A screen the user opened, by its route pattern (/chats/:id: never an ID).
  /// Repeats of the same screen are dropped.
  static void screen(String route) {
    if (route.isEmpty || route == _screen) return;
    _screen = route;
    if (_on) _log(route);
  }

  /// The last screen passed to [screen].
  @visibleForTesting
  static String get current => _screen;

  static void _log(String route) =>
      unawaited(FirebaseAnalytics.instance.logScreenView(screenName: route, screenClass: route).catchError((Object _) {}));
}
