// Routes. A launch gate sends the app to maintenance or force update when the remote config says so;
// otherwise to the app. Real screens arrive in the screen tickets.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/dev/component_gallery.dart';
import '../../features/dev/media_upload_test_screen.dart';
import '../../features/dev/push_test_screen.dart';
import '../../features/launch/launch_screens.dart';
import '../providers.dart';
import '../ui/vibra_loader.dart';

abstract final class Routes {
  static const launch = '/launch';
  static const maintenance = '/maintenance';
  static const update = '/update';
  static const home = '/';
  static const devMedia = '/dev/media';
  static const devPush = '/dev/push';
}

final routerProvider = Provider<GoRouter>((ref) {
  final status = ValueNotifier(ref.read(launchStateProvider).status);
  ref.listen(launchStateProvider, (_, next) => status.value = next.status);
  ref.onDispose(status.dispose);
  final isDev = ref.watch(envProvider).isDev;

  return GoRouter(
    initialLocation: Routes.launch,
    refreshListenable: status,
    redirect: (_, state) {
      final target = switch (status.value) {
        LaunchStatus.loading => Routes.launch,
        LaunchStatus.maintenance => Routes.maintenance,
        LaunchStatus.updateRequired => Routes.update,
        LaunchStatus.ready => null,
      };
      if (target != null) return state.matchedLocation == target ? null : target;
      // Ready: leave the gate screens.
      const gates = {Routes.launch, Routes.maintenance, Routes.update};
      return gates.contains(state.matchedLocation) ? Routes.home : null;
    },
    routes: [
      GoRoute(path: Routes.launch, builder: (_, _) => const VibraLoadingScreen()),
      GoRoute(path: Routes.maintenance, builder: (_, _) => const MaintenanceScreen()),
      GoRoute(path: Routes.update, builder: (_, _) => const ForceUpdateScreen()),
      // Until the first screens land (S01), dev builds open the component gallery.
      GoRoute(path: Routes.home, builder: (_, _) => isDev ? const ComponentGallery() : const VibraLoadingScreen()),
      if (isDev) GoRoute(path: Routes.devMedia, builder: (_, _) => const MediaUploadTestScreen()),
      if (isDev) GoRoute(path: Routes.devPush, builder: (_, _) => const PushTestScreen()),
    ],
  );
});
