import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/app.dart';
import 'package:vibra_app/core/api/api_client.dart';
import 'package:vibra_app/core/db/app_database.dart';
import 'package:vibra_app/core/env.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/push/push_backend.dart';
import 'package:vibra_app/core/push/push_providers.dart';
import 'package:vibra_app/core/storage/secure_store.dart';

const devEnv = Env(flavor: Flavor.dev, apiBaseUrl: 'https://vibra-dev.ngrok-free.app/api/v1', wsUrl: '', sentryDsn: '');
const prodEnv = Env(flavor: Flavor.prod, apiBaseUrl: 'https://api.vibra.app/api/v1', wsUrl: '', sentryDsn: '');

class FakeResponse {
  const FakeResponse(this.status, [this.body, this.headers = const {}]);
  final int status;
  final Object? body;
  final Map<String, String> headers;
}

/// A fake server: routes requests to a handler and records them.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);
  FakeResponse Function(RequestOptions options) handler;
  final requests = <RequestOptions>[];
  bool offline = false;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    if (offline) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    final r = handler(options);
    return ResponseBody.fromString(
      r.body == null ? '' : jsonEncode(r.body),
      r.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final e in r.headers.entries) e.key: [e.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> publicConfig({
  int version = 1,
  bool maintenance = false,
  String message = '',
  String minIos = '1.0.0',
  String minAndroid = '1.0.0',
  Map<String, bool> features = const {'discover': true, 'explore': true},
}) => {
  'version': version,
  'features': features,
  'login': {'google': true, 'apple': true, 'email': false},
  'minAppVersion': {'ios': minIos, 'android': minAndroid},
  'maintenance': {'enabled': maintenance, 'message': message},
  'uploads': {'imageMaxBytes': 307200, 'imageMaxDimension': 1600, 'imageFormats': ['webp'], 'voiceMaxSeconds': 60},
};

AppDatabase memoryDb() => AppDatabase(NativeDatabase.memory());

/// The whole app with a fake API, an in-memory database and a fixed installed version.
Future<({FakeAdapter adapter, AppDatabase db, ProviderContainer container})> pumpVibraApp(
  WidgetTester tester, {
  required FakeResponse Function(RequestOptions) server,
  String installedVersion = '1.0.0',
  TargetPlatform platform = TargetPlatform.android,
  AppDatabase? db,
  Env env = devEnv,
  PushBackend? pushBackend,
}) async {
  final adapter = FakeAdapter(server);
  final database = db ?? memoryDb();
  final store = SecureStore(MemorySecureKeyValue());
  final container = ProviderContainer(
    overrides: [
      envProvider.overrideWithValue(env),
      databaseProvider.overrideWithValue(database),
      secureStoreProvider.overrideWithValue(store),
      dioProvider.overrideWithValue(createDio(env: env, store: store, refresher: noRefresh, adapter: adapter)),
      appVersionProvider.overrideWith((_) async => installedVersion),
      platformProvider.overrideWithValue(platform),
      if (pushBackend != null) pushBackendProvider.overrideWithValue(pushBackend),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const VibraApp()));
  await settle(tester);
  return (adapter: adapter, db: database, container: container);
}

/// Like pumpAndSettle, for screens with looping loaders (they never settle): pumps for a while.
Future<void> settle(WidgetTester tester, {int frames = 20}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Wraps a widget in the app theme and strings for widget tests.
Widget themed(Widget child, {Brightness brightness = Brightness.light}) => VibraTestApp(brightness: brightness, child: child);

class VibraTestApp extends StatelessWidget {
  const VibraTestApp({super.key, required this.child, this.brightness = Brightness.light});
  final Widget child;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: vibraThemeFor(brightness),
    home: Scaffold(body: child),
  );
}
