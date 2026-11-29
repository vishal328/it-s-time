import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/api/api_client.dart';
import 'package:vibra_app/core/config/config_repository.dart';
import 'package:vibra_app/core/storage/secure_store.dart';

import '../helpers.dart';

void main() {
  late FakeAdapter server;
  late ConfigRepository repo;
  var config = publicConfig();

  setUp(() {
    config = publicConfig();
    server = FakeAdapter((req) {
      if (req.headers['If-None-Match'] == 'W/"config-v${config['version']}"') return const FakeResponse(304);
      return FakeResponse(200, config, {'etag': 'W/"config-v${config['version']}"'});
    });
    final dio = createDio(env: devEnv, store: SecureStore(MemorySecureKeyValue()), refresher: noRefresh, adapter: server);
    repo = ConfigRepository(api: createApi(dio), db: memoryDb());
  });

  test('fetches /config without a token and caches it with its ETag', () async {
    final loaded = await repo.load();
    expect(loaded.source, ConfigSource.network);
    expect(loaded.config.version, 1);
    expect(server.requests.single.uri.toString(), 'https://vibra-dev.ngrok-free.app/api/v1/config');
    expect(server.requests.single.headers['Authorization'], isNull);
    expect((await repo.db.readConfig())!.etag, 'W/"config-v1"');
  });

  test('sends the cached ETag and keeps the cache on 304', () async {
    await repo.load();
    final again = await repo.load();
    expect(server.requests.last.headers['If-None-Match'], 'W/"config-v1"');
    expect(again.source, ConfigSource.notModified);
    expect(again.config.version, 1);
  });

  test('a changed config replaces the cache', () async {
    await repo.load();
    config = publicConfig(version: 2, minAndroid: '2.0.0');
    final next = await repo.load();
    expect(next.config.minAppVersion.android, '2.0.0');
    expect((await repo.db.readConfig())!.etag, 'W/"config-v2"');
  });

  test('offline: uses the cached config', () async {
    config = publicConfig(maintenance: true, message: 'Back soon');
    await repo.load();
    server.offline = true;
    final offline = await repo.load();
    expect(offline.source, ConfigSource.cache);
    expect(offline.isOffline, isTrue);
    expect(offline.config.maintenance.message, 'Back soon');
  });

  test('offline with no cache: built-in defaults (no forced update, no maintenance)', () async {
    server.offline = true;
    final loaded = await repo.load();
    expect(loaded.source, ConfigSource.defaults);
    expect(loaded.config.maintenance.enabled, isFalse);
    expect(loaded.config.minAppVersion.ios, '0.0.0');
  });
}
