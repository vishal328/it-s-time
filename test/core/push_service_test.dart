import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/api/api_client.dart';
import 'package:vibra_app/core/push/push_backend.dart';
import 'package:vibra_app/core/push/push_service.dart';
import 'package:vibra_app/core/storage/secure_store.dart';

import '../helpers.dart';

class FakePushBackend implements PushBackend {
  FakePushBackend({this.available = true, this.launch});
  @override
  final bool available;
  final PushMessage? launch;
  final tokenCtl = StreamController<String>.broadcast();
  final foregroundCtl = StreamController<PushMessage>.broadcast();
  final openedCtl = StreamController<PushMessage>.broadcast();
  var inits = 0;
  var tokenRequests = 0;
  bool permission = false;

  @override
  Future<void> init() async => inits++;
  @override
  Future<void> requestToken() async => tokenRequests++;
  @override
  Stream<String> get tokens => tokenCtl.stream;
  @override
  Stream<PushMessage> get foreground => foregroundCtl.stream;
  @override
  Stream<PushMessage> get opened => openedCtl.stream;
  @override
  Future<PushMessage?> launchMessage() async => launch;
  @override
  Future<bool> requestPermission() async => permission = true;
  @override
  Future<bool> hasPermission() async => permission;
}

/// Waits (up to 2 s) for an async chain to reach [done].
Future<void> until(bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(done(), isTrue, reason: 'condition not reached in time');
}

void main() {
  late FakeAdapter api;
  late SecureStore store;
  late List<String> opened;
  late List<PushMessage> shown;

  PushService service(FakePushBackend backend, {Set<String> routes = const {'/dev/push'}}) => PushService(
    backend: backend,
    api: createApi(createDio(env: devEnv, store: store, refresher: noRefresh, adapter: api)),
    store: store,
    appVersion: () async => '1.0.0',
    platform: TargetPlatform.android,
    openRoute: (r) {
      if (!routes.contains(r)) return false;
      opened.add(r);
      return true;
    },
    showForeground: shown.add,
  );

  setUp(() async {
    opened = [];
    shown = [];
    store = SecureStore(MemorySecureKeyValue());
    api = FakeAdapter(
      (req) => FakeResponse(200, {
        'id': '00000000-0000-4000-8000-000000000001',
        'deviceId': 'd',
        'platform': 'android',
        'pushTokenRegistered': true,
        'appVersion': '1.0.0',
        'lastSeenAt': '2026-12-05T10:00:00.000Z',
      }),
    );
  });

  test('without a Firebase app nothing starts', () async {
    final backend = FakePushBackend(available: false);
    await service(backend).start();
    expect(backend.inits, 0);
  });

  test('signed in: registers the device with its FCM token, and again when the token rotates', () async {
    await store.writeTokens(const AuthTokens(accessToken: 'user', refreshToken: ''));
    final backend = FakePushBackend();
    final s = service(backend);
    await s.start();
    expect(backend.tokenRequests, 1);
    backend.tokenCtl.add('fcm-1');
    await until(() => s.state.value.registration == PushRegistration.registered);
    final body = jsonDecode(api.requests.single.data as String) as Map<String, Object?>;
    expect(api.requests.single.path, endsWith('devices'));
    expect(api.requests.single.headers['Authorization'], 'Bearer user');
    expect(body, containsPair('pushToken', 'fcm-1'));
    expect(body, containsPair('platform', 'android'));
    expect(body, containsPair('appVersion', '1.0.0'));
    expect(body['deviceId'], await store.deviceId());
    // AN-03: this app draws message pushes itself.
    expect(body['features'], ['chatNotifications']);

    backend.tokenCtl.add('fcm-2');
    await until(() => api.requests.length == 2);
    expect(jsonDecode(api.requests.last.data as String), containsPair('pushToken', 'fcm-2'));
  });

  test('signed out: no registration until sign-in calls register()', () async {
    final backend = FakePushBackend();
    final s = service(backend);
    await s.start();
    backend.tokenCtl.add('fcm-1');
    await until(() => s.state.value.registration == PushRegistration.signedOut);
    expect(api.requests, isEmpty);
    // A-01's sign-in stores tokens, then:
    await store.writeTokens(const AuthTokens(accessToken: 'user', refreshToken: ''));
    await s.register();
    expect(api.requests, hasLength(1));
  });

  test('a failed registration is reported', () async {
    await store.writeTokens(const AuthTokens(accessToken: 'user', refreshToken: ''));
    api.handler = (_) => const FakeResponse(401, {'code': 'UNAUTHORIZED', 'message': 'x', 'details': null});
    final backend = FakePushBackend();
    final s = service(backend);
    await s.start();
    backend.tokenCtl.add('fcm-1');
    await until(() => s.state.value.registration == PushRegistration.failed);
    expect(s.state.value.error, 'UNAUTHORIZED');
  });

  test('a tapped push opens its route; unknown routes are ignored; the cold-start push too', () async {
    final launch = const PushMessage(title: 'Start', data: {'route': '/dev/push'});
    final backend = FakePushBackend(launch: launch);
    final s = service(backend);
    await s.start();
    expect(opened, ['/dev/push']);
    backend.openedCtl.add(const PushMessage(title: 'Hi', data: {'route': '/nowhere'}));
    backend.openedCtl.add(const PushMessage(title: 'Hi', data: {'route': 'https://evil.example'}));
    await Future<void>.delayed(Duration.zero);
    expect(opened, ['/dev/push']);
    expect(s.state.value.lastOpened!.title, 'Hi');
  });

  test('a push while the app is open is shown in the app', () async {
    final backend = FakePushBackend();
    await service(backend).start();
    backend.foregroundCtl.add(const PushMessage(title: 'New request'));
    await Future<void>.delayed(Duration.zero);
    expect(shown.single.title, 'New request');
  });
}
