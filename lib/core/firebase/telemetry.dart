// Crash reports (Firebase Crashlytics), usage analytics (Google Analytics for Firebase) and app performance
// (Firebase Performance Monitoring: app start, foreground time and every API call) in the Firebase console.
// Release and profile builds only: collection is off in the native config (AndroidManifest.xml,
// Info.plist) and switched on here, so debug builds send nothing. Firebase starts after the first frame
// (opening the app doesn't wait for it); an error before then goes to the console as usual.
// No advertising ID: Analytics runs without it on both platforms (manifest, Podfile).
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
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
      await FirebasePerformance.instance.setPerformanceCollectionEnabled(true);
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

  static void _log(String route) => unawaited(
    FirebaseAnalytics.instance.logScreenView(screenName: route, screenClass: route).catchError((Object _) {}),
  );
}

/// Times every API call for Performance Monitoring (nothing while [Telemetry.on] is false). dart:io calls
/// aren't measured by the native SDK, so the app reports them itself.
class ApiTimings extends Interceptor {
  static const _key = 'telemetry.metric';

  /// The URL as Performance sees it: no query and IDs replaced, so it groups calls and holds no user data.
  @visibleForTesting
  static String pattern(Uri uri) {
    final parts = uri.pathSegments.map((s) => _id.hasMatch(s) ? ':id' : s);
    return Uri(scheme: uri.scheme, host: uri.host, port: uri.hasPort ? uri.port : null, pathSegments: parts).toString();
  }

  // UUIDs, numbers and long tokens (cursor-like or hashed segments).
  static final _id = RegExp(
    r'^([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|\d+|[A-Za-z0-9_-]{24,})$',
    caseSensitive: false,
  );

  static HttpMethod? _method(String m) => switch (m.toUpperCase()) {
    'GET' => HttpMethod.Get,
    'POST' => HttpMethod.Post,
    'PUT' => HttpMethod.Put,
    'PATCH' => HttpMethod.Patch,
    'DELETE' => HttpMethod.Delete,
    'HEAD' => HttpMethod.Head,
    'OPTIONS' => HttpMethod.Options,
    _ => null,
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final method = _method(options.method);
    if (Telemetry.on && method != null) {
      try {
        final metric = FirebasePerformance.instance.newHttpMetric(pattern(options.uri), method);
        options.extra[_key] = metric;
        unawaited(metric.start().catchError((Object _) {}));
      } catch (_) {}
    }
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    _stop(response.requestOptions, response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _stop(err.requestOptions, err.response);
    handler.next(err);
  }

  void _stop(RequestOptions options, Response<dynamic>? response) {
    final metric = options.extra.remove(_key);
    if (metric is! HttpMetric) return;
    try {
      metric.httpResponseCode = response?.statusCode;
      metric.responseContentType = response?.headers.value(Headers.contentTypeHeader);
      final length = int.tryParse(response?.headers.value(Headers.contentLengthHeader) ?? '');
      if (length != null) metric.responsePayloadSize = length;
      unawaited(metric.stop().catchError((Object _) {}));
    } catch (_) {}
  }
}
