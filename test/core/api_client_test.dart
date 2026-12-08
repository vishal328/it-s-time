import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/api/api_client.dart';
import 'package:vibra_app/core/storage/secure_store.dart';

import '../helpers.dart';

void main() {
  test('an ngrok API gets ngrok-skip-browser-warning; another host does not', () async {
    for (final (env, expected) in [(devEnv, '1'), (prodEnv, null)]) {
      final server = FakeAdapter((_) => const FakeResponse(200, {}));
      final dio = createDio(env: env, store: SecureStore(MemorySecureKeyValue()), refresher: noRefresh, adapter: server);
      await dio.get<dynamic>('health');
      expect(server.requests.single.headers['ngrok-skip-browser-warning'], expected);
    }
  });

  test('adds the access token; one refresh for parallel 401s, then retries with the new token', () async {
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    var refreshes = 0;
    final gate = Completer<void>();
    Future<AuthTokens?> refresher(String refreshToken) async {
      refreshes++;
      expect(refreshToken, 'r1');
      await gate.future;
      return const AuthTokens(accessToken: 'new', refreshToken: 'r2');
    }

    final server = FakeAdapter(
      (req) => req.headers['Authorization'] == 'Bearer new'
          ? const FakeResponse(200, {'ok': true})
          : const FakeResponse(401, {'code': 'UNAUTHORIZED', 'message': 'x', 'details': null}),
    );
    final dio = createDio(env: devEnv, store: store, refresher: refresher, adapter: server);
    final calls = [dio.get<dynamic>('a'), dio.get<dynamic>('b'), dio.get<dynamic>('c')];
    await Future<void>.delayed(const Duration(milliseconds: 20));
    gate.complete();
    final results = await Future.wait(calls);
    expect(results.map((r) => r.statusCode), [200, 200, 200]);
    expect(refreshes, 1);
    expect((await store.readTokens())!.accessToken, 'new');
  });

  test('a failed refresh clears the tokens and signs out', () async {
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'old', refreshToken: 'r1'));
    var signedOut = 0;
    final server = FakeAdapter((_) => const FakeResponse(401, {'code': 'SESSION_EXPIRED', 'message': 'ended', 'details': null}));
    final dio = createDio(env: devEnv, store: store, refresher: noRefresh, adapter: server, onSignedOut: () => signedOut++);
    final err = await dio.get<dynamic>('me').then<Object?>((_) => null, onError: (Object e) => e);
    expect(err, isA<DioException>());
    expect(ApiException.from(err! as DioException).code, 'SESSION_EXPIRED');
    expect(await store.readTokens(), isNull);
    expect(signedOut, 1);
  });

  test('network failures map to OFFLINE', () async {
    final server = FakeAdapter((_) => const FakeResponse(200))..offline = true;
    final dio = createDio(env: devEnv, store: SecureStore(MemorySecureKeyValue()), refresher: noRefresh, adapter: server);
    final err = await dio.get<dynamic>('x').then<Object?>((_) => null, onError: (Object e) => e);
    expect(ApiException.from(err! as DioException).code, 'OFFLINE');
  });
}
