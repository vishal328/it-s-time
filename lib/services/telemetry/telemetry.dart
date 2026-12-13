import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';

/// Analytics, Crashlytics and Performance behind one small API.
///
/// - Off until [init] runs after `Firebase.initializeApp` succeeds, so
///   tests, background isolates and a failed Firebase start are no-ops.
/// - Collects in release and profile builds. Debug builds only collect
///   with `--dart-define=TELEMETRY=true` (to check DebugView), so test
///   runs never pollute the dashboards.
/// - Never sends personal data: no names, note or reminder text, places
///   or file names. Callers pass ids of kinds, counts and flags only.
/// - Never throws: telemetry must not break the app.
abstract final class Telemetry {
  static const _forceInDebug = bool.fromEnvironment('TELEMETRY');

  static bool _ready = false;

  /// Console echo of events in debug runs (not under `flutter test`).
  static final bool _echo =
      kDebugMode && !Platform.environment.containsKey('FLUTTER_TEST');

  /// Tests: sees every event (`screen_view` included) even while off.
  @visibleForTesting
  static void Function(String name, Map<String, Object> params)? sink;

  @visibleForTesting
  static void resetForTest() {
    _lastScreen = null;
    sink = null;
  }

  /// Whether events actually leave the phone.
  static bool get collecting => _ready && (!kDebugMode || _forceInDebug);

  static FirebaseAnalytics get _analytics => FirebaseAnalytics.instance;
  static FirebaseCrashlytics get _crashlytics => FirebaseCrashlytics.instance;

  /// Call once Firebase is up.
  static Future<void> init() async {
    final on = !kDebugMode || _forceInDebug;
    await _crashlytics.setCrashlyticsCollectionEnabled(on);
    await _analytics.setAnalyticsCollectionEnabled(on);
    await FirebasePerformance.instance.setPerformanceCollectionEnabled(on);
    _ready = true;
  }

  // ------------------------------------------------------------ Analytics

  /// [name]: snake_case, at most 40 chars. [params]: strings (≤100 chars),
  /// numbers or bools; null values are dropped.
  static void event(String name, [Map<String, Object?> params = const {}]) {
    final clean = <String, Object>{
      for (final MapEntry(:key, :value) in params.entries)
        if (value != null)
          key: switch (value) {
            final bool b => b ? 1 : 0, // Analytics has no bool type.
            final num n => n,
            _ => '$value'.length > 100 ? '$value'.substring(0, 100) : '$value',
          },
    };
    if (_echo) debugPrint('[event] $name $clean');
    sink?.call(name, clean);
    if (!_ready) return;
    _guard(() => _analytics.logEvent(name: name, parameters: clean));
  }

  static String? _lastScreen;

  /// A screen came into view (routes and tabs). Repeats are ignored.
  static void screen(String name) {
    if (name == _lastScreen) return;
    _lastScreen = name;
    if (_echo) debugPrint('[screen] $name');
    sink?.call('screen_view', {'screen_name': name});
    if (!_ready) return;
    _guard(() => _analytics.logScreenView(screenName: name, screenClass: name));
    _guard(() => _crashlytics.log('screen: $name'));
    _guard(() => _crashlytics.setCustomKey('screen', name));
  }

  /// The user's Support ID on every crash and event, so support can find
  /// them by the code shown in Settings.
  static void userId(String id) {
    if (!_ready) return;
    _guard(() => _analytics.setUserId(id: id));
    _guard(() => _crashlytics.setUserIdentifier(id));
  }

  /// Segments the dashboards (e.g. `app_language`). Never personal data.
  static void userProperty(String name, String? value) {
    if (!_ready) return;
    _guard(() => _analytics.setUserProperty(name: name, value: value));
    _guard(() => _crashlytics.setCustomKey(name, value ?? ''));
  }

  // ---------------------------------------------------------- Crashlytics

  /// A breadcrumb shown with the next crash report.
  static void breadcrumb(String message) {
    if (!_ready) return;
    _guard(() => _crashlytics.log(message));
  }

  /// A caught error that was handled but should be looked at.
  static void nonFatal(Object error, StackTrace? stack, {String? reason}) {
    if (!_ready) return;
    _guard(
      () => _crashlytics.recordError(
        error,
        stack ?? StackTrace.current,
        reason: reason,
      ),
    );
  }

  /// An uncaught error (the global handlers in `main.dart`).
  static void fatal(Object error, StackTrace? stack, {String? reason}) {
    if (!_ready) return;
    _guard(
      () => _crashlytics.recordError(error, stack, reason: reason, fatal: true),
    );
  }

  static void flutterError(FlutterErrorDetails details) {
    if (!_ready) return;
    _guard(() => _crashlytics.recordFlutterFatalError(details));
  }

  // ---------------------------------------------------------- Performance

  /// Times [run] as custom trace [name] (snake_case, ≤100 chars). The
  /// trace gets a `success` attribute, so failures are easy to filter.
  static Future<T> trace<T>(
    String name,
    Future<T> Function() run, {
    Map<String, String> attributes = const {},
  }) async {
    Trace? t;
    if (_ready) {
      try {
        t = FirebasePerformance.instance.newTrace(name);
        attributes.forEach(t.putAttribute);
        await t.start();
      } on Object {
        t = null;
      }
    }
    var ok = false;
    try {
      final result = await run();
      ok = true;
      return result;
    } finally {
      if (t != null) {
        final trace = t;
        _guard(() async {
          trace.putAttribute('success', '$ok');
          await trace.stop();
        });
      }
    }
  }

  /// Starts an HTTP metric; null when telemetry is off.
  static HttpMetric? httpMetric(Uri url, HttpMethod method) {
    if (!_ready) return null;
    try {
      return FirebasePerformance.instance.newHttpMetric(
        url.replace(query: '').toString(), // No coordinates or search text.
        method,
      );
    } on Object {
      return null;
    }
  }

  static void _guard(FutureOr<void> Function() run) {
    try {
      final f = run();
      if (f is Future<void>) {
        f.catchError((Object e) => debugPrint('Telemetry: $e'));
      }
    } on Object catch (e) {
      debugPrint('Telemetry: $e');
    }
  }
}
