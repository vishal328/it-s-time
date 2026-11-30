// Routes. A launch gate sends the app to maintenance or force update when the remote config says so.
// Then the session decides: signed out → Welcome (S01); signed in → the onboarding step the API
// reported, or Home once onboarding is done.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/avatar/presentation/avatar_studio_screen.dart';
import '../../features/dev/component_gallery.dart';
import '../../features/dev/media_upload_test_screen.dart';
import '../../features/dev/push_test_screen.dart';
import '../../features/dev/session_test_screen.dart';
import '../../features/launch/launch_screens.dart';
import '../auth/session.dart';
import '../providers.dart';
import '../storage/secure_store.dart';
import '../ui/vibra_loader.dart';

abstract final class Routes {
  static const launch = '/launch';
  static const maintenance = '/maintenance';
  static const update = '/update';
  static const welcome = '/welcome';
  static const home = '/';
  static const onboardingPrefix = '/onboarding';
  static String onboarding(String step) => '$onboardingPrefix/$step';
  /// S15 Avatar Studio (also opened from onboarding S03's Customize).
  static const avatarStudio = '/me/avatar';
  static const devMedia = '/dev/media';
  static const devPush = '/dev/push';
  static const devSession = '/dev/session';
  static const devGallery = '/dev/gallery';
}

/// Where a signed-in user starts: their onboarding step, or Home when it is done.
String startRoute(StoredUser user) => user.onboarded ? Routes.home : Routes.onboarding(user.onboardingStep);

/// The redirect, separate so it can be tested without widgets.
String? redirectFor({required LaunchStatus launch, required Session session, required String location}) {
  final gate = switch (launch) {
    LaunchStatus.loading => Routes.launch,
    LaunchStatus.maintenance => Routes.maintenance,
    LaunchStatus.updateRequired => Routes.update,
    LaunchStatus.ready => null,
  };
  String? to(String target) => location == target ? null : target;
  if (gate != null) return to(gate);
  switch (session.status) {
    case SessionStatus.unknown:
      return to(Routes.launch);
    case SessionStatus.signedOut:
      return to(Routes.welcome);
    case SessionStatus.signedIn:
      final user = session.user!;
      const entry = {Routes.launch, Routes.maintenance, Routes.update, Routes.welcome};
      if (entry.contains(location)) return startRoute(user);
      // Onboarding comes first (its Avatar Studio included); developer screens stay reachable in dev builds.
      if (!user.onboarded &&
          !location.startsWith(Routes.onboardingPrefix) &&
          location != Routes.avatarStudio &&
          !location.startsWith('/dev/')) {
        return startRoute(user);
      }
      return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final launch = ValueNotifier(ref.read(launchStateProvider).status);
  final session = ValueNotifier(ref.read(sessionProvider));
  ref.listen(launchStateProvider, (_, next) => launch.value = next.status);
  ref.listen(sessionProvider, (_, next) => session.value = next);
  ref.onDispose(launch.dispose);
  ref.onDispose(session.dispose);
  final isDev = ref.watch(envProvider).isDev;

  return GoRouter(
    initialLocation: Routes.launch,
    refreshListenable: Listenable.merge([launch, session]),
    redirect: (_, state) =>
        redirectFor(launch: launch.value, session: session.value, location: state.matchedLocation),
    routes: [
      GoRoute(path: Routes.launch, builder: (_, _) => const VibraLoadingScreen()),
      GoRoute(path: Routes.maintenance, builder: (_, _) => const MaintenanceScreen()),
      GoRoute(path: Routes.update, builder: (_, _) => const ForceUpdateScreen()),
      GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: Routes.avatarStudio, builder: (_, _) => const AvatarStudioScreen()),
      // Home (S06) and onboarding (S02–S05) arrive in their tickets. Until then dev builds open the
      // component gallery and a session screen for the onboarding step.
      GoRoute(path: Routes.home, builder: (_, _) => isDev ? const ComponentGallery() : const VibraLoadingScreen()),
      GoRoute(
        path: '${Routes.onboardingPrefix}/:step',
        builder: (_, state) =>
            isDev ? SessionTestScreen(step: state.pathParameters['step']) : const VibraLoadingScreen(),
      ),
      if (isDev) GoRoute(path: Routes.devMedia, builder: (_, _) => const MediaUploadTestScreen()),
      if (isDev) GoRoute(path: Routes.devPush, builder: (_, _) => const PushTestScreen()),
      if (isDev) GoRoute(path: Routes.devSession, builder: (_, _) => const SessionTestScreen()),
      if (isDev) GoRoute(path: Routes.devGallery, builder: (_, _) => const ComponentGallery()),
    ],
  );
});
