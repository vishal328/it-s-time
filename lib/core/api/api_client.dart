// The one Dio every API call goes through (the generated VibraApi uses it): base URL from lib/core/env.dart,
// the ngrok-skip-browser-warning header for an ngrok API, the access token on every request, and one token
// refresh (shared by parallel requests) when the API answers 401.
import 'dart:async';

import 'package:dio/dio.dart';

import '../env.dart';
import '../firebase/telemetry.dart';
import '../storage/secure_store.dart';
import 'generated/vibra_api.dart';

/// Every error the API sends: { code, message, details }.
class ApiException implements Exception {
  const ApiException({required this.status, required this.code, required this.message, this.details});
  final int? status;
  final String code;
  final String message;
  final Object? details;

  static ApiException from(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['code'] is String) {
      return ApiException(
        status: e.response?.statusCode,
        code: data['code'] as String,
        message: (data['message'] as String?) ?? '',
        details: data['details'],
      );
    }
    final offline = e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout;
    return ApiException(status: e.response?.statusCode, code: offline ? 'OFFLINE' : 'NETWORK', message: e.message ?? '');
  }

  @override
  String toString() => 'ApiException($status $code: $message)';
}

/// Exchanges a refresh token for new tokens. Returns null when the server ended the session (the user
/// must sign in again); throws when the server couldn't be reached (the session is kept).
typedef TokenRefresher = Future<AuthTokens?> Function(String refreshToken);

/// Requests marked with this extra key are sent without the access token (sign-in, refresh, /config).
const kSkipAuth = 'vibra.skipAuth';
const _kRetried = 'vibra.retried';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.dio, required this.store, required this.refresher, this.onSignedOut});

  final Dio dio;
  final SecureStore store;
  final TokenRefresher refresher;

  /// Called when a refresh fails: the tokens are cleared and the user must sign in again. The session
  /// sets it once it exists.
  void Function()? onSignedOut;

  Future<AuthTokens?>? _refreshing;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.extra[kSkipAuth] != true) {
      // A renewal running (the one on launch): use its new token rather than the old one.
      await settled();
      final tokens = await store.readTokens();
      if (tokens != null) options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    final hadToken = req.headers['Authorization'] != null;
    if (err.response?.statusCode != 401 || !hadToken || req.extra[_kRetried] == true || req.extra[kSkipAuth] == true) {
      return handler.next(err);
    }
    final AuthTokens? tokens;
    try {
      tokens = await _refreshOnce();
    } catch (_) {
      return handler.next(err);
    }
    if (tokens == null) return handler.next(err);
    try {
      req.extra[_kRetried] = true;
      req.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      handler.resolve(await dio.fetch<dynamic>(req));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Renews the tokens now (the app does this on launch). Shares a refresh already running: a refresh
  /// token works once, so two refreshes at the same time would end the session.
  /// Null: the session is over. Throws when the server couldn't be reached.
  Future<AuthTokens?> refreshNow() => _refreshOnce();

  /// Waits for a refresh already running, if any (its outcome doesn't matter here).
  Future<void> settled() async {
    final running = _refreshing;
    if (running == null) return;
    try {
      await running;
    } catch (_) {}
  }

  /// One refresh at a time: requests that fail together wait for the same refresh.
  Future<AuthTokens?> _refreshOnce() => _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<AuthTokens?> _refresh() async {
    final current = await store.readTokens();
    // Network errors propagate and keep the tokens.
    final next = current == null ? null : await refresher(current.refreshToken);
    if (next == null) {
      await store.clearTokens();
      onSignedOut?.call();
      return null;
    }
    await store.writeTokens(next);
    return next;
  }
}

Dio createDio({
  required Env env,
  required SecureStore store,
  required TokenRefresher refresher,
  void Function()? onSignedOut,
  HttpClientAdapter? adapter,
  String Function()? language,
  void Function(bool reachable)? onReachability,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: env.apiBaseUrl.endsWith('/') ? env.apiBaseUrl : '${env.apiBaseUrl}/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        // Lets the app reach the API through ngrok without its browser warning page.
        if (Uri.tryParse(env.apiBaseUrl)?.host.contains('ngrok') ?? false) 'ngrok-skip-browser-warning': '1',
      },
    ),
  );
  if (adapter != null) dio.httpClientAdapter = adapter;
  // Performance Monitoring: how long each call takes (release builds only).
  dio.interceptors.add(ApiTimings());
  // S-07: every request says the app language (server texts, catalogs, pushes).
  if (language != null) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers['Accept-Language'] = language();
          handler.next(options);
        },
      ),
    );
  }
  // Offline support: every answer says the API is reachable, a failed connection says it is not.
  if (onReachability != null) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onResponse: (response, handler) {
          onReachability(true);
          handler.next(response);
        },
        onError: (e, handler) {
          if (e.response != null) {
            onReachability(true);
          } else if (e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout) {
            onReachability(false);
          }
          handler.next(e);
        },
      ),
    );
  }
  dio.interceptors.add(AuthInterceptor(dio: dio, store: store, refresher: refresher, onSignedOut: onSignedOut));
  return dio;
}

/// The generated client on top of [dio].
VibraApi createApi(Dio dio) => VibraApi(dio);

/// The session's interceptor on a Dio from [createDio].
AuthInterceptor authInterceptorOf(Dio dio) => dio.interceptors.whereType<AuthInterceptor>().first;

/// A refresher that never renews (tests): a 401 ends the session.
Future<AuthTokens?> noRefresh(String _) async => null;

/// Riverpod retries failed providers by default; a refusal (404 not found, 403) will not change, so
/// only network and server errors are retried (briefly).
Duration? retryOnlyTransient(int count, Object error) {
  final status = error is ApiException ? error.status : null;
  if (status != null && status >= 400 && status < 500) return null;
  return count < 3 ? Duration(milliseconds: 400 * (1 << count)) : null;
}
