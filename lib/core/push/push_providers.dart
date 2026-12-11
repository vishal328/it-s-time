import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session.dart';
import '../providers.dart';
import '../router/router.dart';
import '../ui/vibra_toast.dart';
import '../../features/home/live_sync.dart';
import 'push_backend.dart';
import 'push_service.dart';

final pushBackendProvider = Provider<PushBackend>((ref) => FirebasePushBackend(ref.watch(envProvider).firebase));

final pushServiceProvider = Provider<PushService>((ref) {
  final router = ref.watch(routerProvider);
  String? pending;

  // A push tapped while the app is still starting waits for the launch gate (config, update check).
  void go(String route) => router.go(route);
  ref.listen(launchStateProvider, (_, next) {
    if (next.status == LaunchStatus.ready && pending != null) {
      final route = pending!;
      pending = null;
      go(route);
    }
  });

  final service = PushService(
    backend: ref.watch(pushBackendProvider),
    api: ref.watch(apiProvider),
    store: ref.watch(secureStoreProvider),
    appVersion: () => ref.read(appVersionProvider.future),
    openRoute: (route) {
      // Only screens the app has; anything else is ignored.
      if (router.configuration.findMatch(Uri.parse(route)).isEmpty) return false;
      if (ref.read(launchStateProvider).status == LaunchStatus.ready) {
        go(route);
      } else {
        pending = route;
      }
      return true;
    },
    showForeground: (m) {
      // Inside the navigator's overlay: the navigator's own context sits above it (no toast there).
      final context = router.routerDelegate.navigatorKey.currentState?.overlay?.context;
      final text = m.title ?? m.body;
      if (context != null && text != null) VibraToast.show(context, text);
      // The bell, and what the push is about (a follow, a visitor, a like...), follow at once.
      ref.read(liveSyncProvider).onPush(m.data);
    },
  );
  // After every sign-in: this device and its FCM token for the new account (F-10).
  ref.listen(sessionProvider, (previous, next) {
    if (next.status == SessionStatus.signedIn && previous?.status != SessionStatus.signedIn) {
      service.register();
    }
  });
  ref.onDispose(service.dispose);
  return service;
});

/// Started once by the app (app.dart).
final pushStartupProvider = FutureProvider<void>((ref) => ref.watch(pushServiceProvider).start());
