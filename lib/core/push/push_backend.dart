// The FCM calls the app makes, behind an interface so tests can fake them. Firebase is initialised
// from env/<flavor>.json (no google-services.json or GoogleService-Info.plist needed).
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../env.dart';

/// A push as the app sees it.
class PushMessage {
  const PushMessage({this.title, this.body, this.data = const {}});
  final String? title;
  final String? body;
  final Map<String, String> data;

  /// The app screen to open when tapped (data.route).
  String? get route => data['route'];

  static PushMessage fromRemote(RemoteMessage m) => PushMessage(
    title: m.notification?.title,
    body: m.notification?.body,
    data: {for (final e in m.data.entries) e.key: '${e.value}'},
  );
}

abstract interface class PushBackend {
  /// False when this build has no Firebase app (push off).
  bool get available;
  Future<void> init();

  /// Asks FCM to register this app instance; the token then arrives on [tokens].
  Future<void> requestToken();

  /// The FCM registration token: first after [requestToken], then whenever FCM rotates it.
  Stream<String> get tokens;

  /// Pushes that arrive while the app is open.
  Stream<PushMessage> get foreground;

  /// Pushes tapped while the app was in the background.
  Stream<PushMessage> get opened;

  /// The push that started the app from a tap (cold start), once.
  Future<PushMessage?> launchMessage();

  /// Asks the user (iOS alert, Android 13+ POST_NOTIFICATIONS). The app flow does this in A-04.
  Future<bool> requestPermission();
  Future<bool> hasPermission();
}

class FirebasePushBackend implements PushBackend {
  FirebasePushBackend(this._env);
  final FirebaseEnv? _env;
  FirebaseMessaging get _m => FirebaseMessaging.instance;

  @override
  bool get available => _env != null;

  @override
  Future<void> init() async {
    final e = _env!;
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
    // iOS: show pushes that arrive while the app is open as a banner too.
    await _m.setForegroundNotificationPresentationOptions(alert: false, badge: true, sound: true);
  }

  @override
  Future<void> requestToken() => _m.register();

  @override
  Stream<String> get tokens => _m.onRegistered;

  @override
  Stream<PushMessage> get foreground => FirebaseMessaging.onMessage.map(PushMessage.fromRemote);

  @override
  Stream<PushMessage> get opened => FirebaseMessaging.onMessageOpenedApp.map(PushMessage.fromRemote);

  @override
  Future<PushMessage?> launchMessage() async {
    final m = await _m.getInitialMessage();
    return m == null ? null : PushMessage.fromRemote(m);
  }

  @override
  Future<bool> requestPermission() async {
    final s = await _m.requestPermission();
    return s.authorizationStatus == AuthorizationStatus.authorized ||
        s.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<bool> hasPermission() async {
    final s = await _m.getNotificationSettings();
    return s.authorizationStatus == AuthorizationStatus.authorized ||
        s.authorizationStatus == AuthorizationStatus.provisional;
  }
}
