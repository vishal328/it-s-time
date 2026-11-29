import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/storage/secure_store.dart';

void main() {
  test('keeps tokens and a stable device ID in secure storage', () async {
    final kv = MemorySecureKeyValue();
    final store = SecureStore(kv);
    expect(await store.readTokens(), isNull);
    await store.writeTokens(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    expect((await store.readTokens())!.refreshToken, 'r');
    await store.clearTokens();
    expect(await store.readTokens(), isNull);

    final id = await store.deviceId();
    expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(await SecureStore(kv).deviceId(), id);
  });
}
