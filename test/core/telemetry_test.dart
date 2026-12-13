import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/env.dart';
import 'package:vibra_app/core/firebase/telemetry.dart';

void main() {
  test('debug builds and tests send nothing: Firebase is never started', () async {
    await Telemetry.start(Env.app.firebase);
    expect(Telemetry.on, isFalse);
    // The screen is remembered (to log once Firebase is up), nothing is sent.
    Telemetry.screen('/chats/:id');
    expect(Telemetry.current, '/chats/:id');
  });

  test('the error handlers keep the earlier ones', () {
    final savedFlutter = FlutterError.onError;
    final savedAsync = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = savedFlutter;
      PlatformDispatcher.instance.onError = savedAsync;
    });
    var flutterSeen = 0;
    var asyncSeen = 0;
    FlutterError.onError = (_) => flutterSeen++;
    PlatformDispatcher.instance.onError = (_, _) {
      asyncSeen++;
      return true;
    };
    Telemetry.installErrorHandlers();
    FlutterError.onError!(FlutterErrorDetails(exception: Exception('x')));
    expect(PlatformDispatcher.instance.onError!(Exception('y'), StackTrace.empty), isTrue);
    expect((flutterSeen, asyncSeen), (1, 1));
  });

  test('API timings: the URL holds no IDs, cursors or query', () {
    String of(String url) => ApiTimings.pattern(Uri.parse(url));
    expect(
      of('https://api-vibra.zgram.org/api/v1/chats/3f2b7c1e-9a4d-4b8e-8f1a-2c3d4e5f6a7b/messages?cursor=abc'),
      'https://api-vibra.zgram.org/api/v1/chats/:id/messages',
    );
    expect(of('https://api-vibra.zgram.org/api/v1/posts/12345'), 'https://api-vibra.zgram.org/api/v1/posts/:id');
    expect(of('https://api-vibra.zgram.org/api/v1/config'), 'https://api-vibra.zgram.org/api/v1/config');
  });
}
