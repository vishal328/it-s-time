// Push in the app: registers this device and its FCM token with the API after sign-in (and when the
// token changes), opens the screen a tapped push points to, and shows pushes that arrive while the app
// is open as a toast. The permission prompt itself belongs to onboarding (A-04).
import 'dart:async';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/generated/vibra_api.dart';
import '../storage/secure_store.dart';
import 'push_backend.dart';

enum PushRegistration { off, signedOut, noToken, registered, failed }

class PushState {
  const PushState({this.registration = PushRegistration.off, this.lastOpened, this.error});
  final PushRegistration registration;

  /// The last push the user tapped (for the dev Push test screen).
  final PushMessage? lastOpened;
  final String? error;

  PushState copyWith({PushRegistration? registration, PushMessage? lastOpened, String? error}) =>
      PushState(registration: registration ?? this.registration, lastOpened: lastOpened ?? this.lastOpened, error: error);
}

class PushService {
  PushService({
    required this.backend,
    required this.api,
    required this.store,
    required this.appVersion,
    required this.openRoute,
    this.showForeground,
    TargetPlatform? platform,
  }) : _platform = platform ?? defaultTargetPlatform;

  final PushBackend backend;
  final VibraApi api;
  final SecureStore store;
  final Future<String> Function() appVersion;

  /// Opens an app route; returns false when the app has no such screen (then nothing happens).
  final bool Function(String route) openRoute;
  final void Function(PushMessage message)? showForeground;
  final TargetPlatform _platform;

  final state = ValueNotifier(const PushState());
  final _subs = <StreamSubscription<Object?>>[];
  String? _token;

  Future<void> start() async {
    if (!backend.available) return;
    try {
      await _start();
    } catch (e) {
      debugPrint('push: start failed: $e');
      state.value = state.value.copyWith(registration: PushRegistration.failed, error: '$e');
    }
  }

  Future<void> _start() async {
    await backend.init();
    _subs
      ..add(
        backend.tokens.listen((t) {
          _token = t;
          // Debug builds: the push ID, to send this phone a test push (Firebase direct send by
          // installation ID, or admin's test push once registered). Never printed in release.
          if (kDebugMode) debugPrint('push: installation id (FID): $t');
          register();
        }),
      )
      ..add(backend.opened.listen(_open))
      ..add(backend.foreground.listen((m) => showForeground?.call(m)));
    final launch = await backend.launchMessage();
    if (launch != null) _open(launch);
    state.value = state.value.copyWith(registration: PushRegistration.noToken);
    await backend.requestToken();
  }

  void _open(PushMessage m) {
    state.value = state.value.copyWith(lastOpened: m);
    final route = m.route;
    if (route != null && route.startsWith('/')) openRoute(route);
  }

  /// Sends this device and its FCM token to the API. Call after sign-in (A-01); it also runs when the
  /// token arrives and whenever FCM rotates it. Does nothing when signed out.
  Future<void> register() async {
    if (!backend.available) return;
    if (await store.readTokens() == null) {
      state.value = state.value.copyWith(registration: PushRegistration.signedOut);
      return;
    }
    final pushToken = _token;
    if (pushToken == null) {
      state.value = state.value.copyWith(registration: PushRegistration.noToken);
      return;
    }
    try {
      await api.devices.registerDevice(
        body: DeviceRegisterBody(
          deviceId: await store.deviceId(),
          platform: _platform == TargetPlatform.iOS ? DeviceRegisterBodyPlatform.ios : DeviceRegisterBodyPlatform.android,
          pushToken: pushToken,
          appVersion: await appVersion(),
          osVersion: _osVersion(),
          locale: PlatformDispatcher.instance.locale.toLanguageTag(),
          timezone: await deviceTimezone(),
          // AN-03: this app draws message pushes itself (sender's face, conversation).
          features: const [DeviceRegisterBodyFeaturesItem.chatNotifications],
        ),
      );
      state.value = state.value.copyWith(registration: PushRegistration.registered);
      if (kDebugMode) debugPrint('push: registered with the server ($_platform)');
    } on DioException catch (e) {
      if (kDebugMode) debugPrint('push: server registration failed: ${ApiException.from(e).code}');
      state.value = state.value.copyWith(registration: PushRegistration.failed, error: ApiException.from(e).code);
    }
  }

  String? _osVersion() {
    try {
      final v = Platform.operatingSystemVersion;
      return v.length > 32 ? v.substring(0, 32) : v;
    } catch (_) {
      return null;
    }
  }

  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
    state.dispose();
  }
}

const _device = MethodChannel('vibra/device');

/// The phone's IANA time zone (Asia/Kolkata), which the server needs for local-time pushes; the
/// abbreviation (IST) only when the platform cannot say.
Future<String> deviceTimezone() async {
  if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return DateTime.now().timeZoneName;
  try {
    final tz = await _device.invokeMethod<String>('timezone');
    if (tz != null && tz.isNotEmpty) return tz;
  } catch (_) {
    // No native side (tests, other platforms).
  }
  return DateTime.now().timeZoneName;
}
