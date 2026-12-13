// Routes. A launch gate sends the app to maintenance or force update when the remote config says so.
// Then the session decides: signed out → Welcome (S01); signed in → the onboarding step the API
// reported, or Home once onboarding is done.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../firebase/telemetry.dart';
import '../ui/nav_bar_backdrop.dart';
import '../ui/liquid_glass.dart';
import '../l10n/l10n.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/achievements/achievements_screen.dart';
import '../../features/avatar/presentation/avatar_studio_screen.dart';
import '../../features/notifications/notification_settings_screen.dart';
import '../../features/settings/account_screen.dart';
import '../../features/settings/appearance_screen.dart';
import '../../features/settings/language_screen.dart';
import '../../features/help/help_screens.dart';
import '../../features/verification/verification_screen.dart';
import '../../features/settings/block_list_screen.dart';
import '../../features/settings/privacy_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/explore/presentation/create_post_screen.dart';
import '../../features/explore/presentation/explore_screen.dart';
import '../../features/explore/presentation/explore_search_screen.dart';
import '../../features/explore/data/posts_controller.dart';
import '../../features/explore/presentation/post_detail_screen.dart';
import '../../features/avatar/vibra_avatar.dart';
import '../../features/follows/data/follows_controller.dart';
import '../../features/follows/presentation/follows_screen.dart';
import '../../features/onboarding/presentation/onboarding_page.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/my_profile_screen.dart';
import '../../features/profile/presentation/my_tags_screen.dart';
import '../../features/profile/presentation/user_profile_screen.dart';
import '../../features/visitors/data/visitors_controller.dart';
import '../../features/visitors/presentation/visitors_screen.dart';
import '../../features/dev/component_gallery.dart';
import '../../features/dev/location_test_screen.dart';
import '../../features/dev/media_upload_test_screen.dart';
import '../../features/dev/push_test_screen.dart';
import '../../features/dev/session_test_screen.dart';
import '../../features/chats/presentation/conversation_screen.dart';
import '../../features/chats/presentation/requests_screen.dart';
import '../../features/home/home_shell.dart';
import '../../features/home/live_sync.dart' show HomeSection;
import '../../features/match/match_screen.dart';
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
  static const profile = '/profile';
  static const devMedia = '/dev/media';
  static const devPush = '/dev/push';
  static const devSession = '/dev/session';
  static const devGallery = '/dev/gallery';
  static const devLocation = '/dev/location';
}

/// The server's onboarding steps, in order.
const onboardingOrder = ['details', 'avatar', 'tags', 'vibe', 'done'];

/// Where a signed-in user starts: their onboarding step, or Home when it is done.
String startRoute(StoredUser user) => user.onboarded ? Routes.home : Routes.onboarding(user.onboardingStep);

/// Links that open content (share links); kept while the person signs in or finishes onboarding.
bool isContentLink(String location) => location.startsWith('/u/') || location.startsWith('/users/');

/// A content link that arrived before the app could open it.
class PendingLink {
  String? location;
}

/// The redirect, separate so it can be tested without widgets.
String? redirectFor({required LaunchStatus launch, required Session session, required String location, PendingLink? pending}) {
  final result = _redirect(launch: launch, session: session, location: location);
  if (pending == null) return result;
  // Remember a share link the person could not open yet; open it once they are in.
  if (result != null && isContentLink(location)) pending.location = location;
  final ready = session.status == SessionStatus.signedIn && session.user!.onboarded && launch == LaunchStatus.ready;
  if (ready && pending.location != null && (result == Routes.home || location == Routes.home)) {
    final target = pending.location;
    pending.location = null;
    return target;
  }
  return result;
}

String? _redirect({required LaunchStatus launch, required Session session, required String location}) {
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
      final onboardingStep = location.startsWith('${Routes.onboardingPrefix}/')
          ? location.substring(Routes.onboardingPrefix.length + 1)
          : null;
      if (onboardingStep != null) {
        // Done: only the notifications screen that ends onboarding is left (and the vibe screen while it
        // moves on to it); Home otherwise.
        if (user.onboarded) return onboardingStep == 'permissions' || onboardingStep == 'vibe' ? null : Routes.home;
        // Not done: no skipping ahead of the server's step.
        final at = onboardingOrder.indexOf(user.onboardingStep);
        final wanted = onboardingOrder.indexOf(onboardingStep);
        if (wanted < 0 || wanted > at) return startRoute(user);
        return null;
      }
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
  final pending = PendingLink();

  final router = GoRouter(
    initialLocation: Routes.launch,
    refreshListenable: Listenable.merge([launch, session]),
    redirect: (_, state) => redirectFor(launch: launch.value, session: session.value, location: state.matchedLocation, pending: pending),
    routes: [
      GoRoute(
        path: Routes.launch,
        builder: (_, _) => NavBarBackdrop(child: const VibraLoadingScreen()),
      ),
      GoRoute(
        path: Routes.maintenance,
        builder: (_, _) => NavBarBackdrop(child: const MaintenanceScreen()),
      ),
      GoRoute(
        path: Routes.update,
        builder: (_, _) => NavBarBackdrop(child: const ForceUpdateScreen()),
      ),
      GoRoute(
        path: Routes.welcome,
        builder: (_, _) => NavBarBackdrop(child: const WelcomeScreen()),
      ),
      // Draft mode when opened with an avatar (onboarding S03's Customize): Save returns it.
      GoRoute(
        path: Routes.avatarStudio,
        builder: (_, state) =>
            NavBarBackdrop(child: AvatarStudioScreen(initial: state.extra is AvatarConfig ? state.extra! as AvatarConfig : null)),
      ),
      // Home (S06) arrives with the tab shell (D-04); until then dev builds open the component gallery
      // and other builds My profile.
      GoRoute(
        path: Routes.home,
        builder: (_, _) => NavBarBackdrop(child: const HomeShell()),
      ),
      GoRoute(
        path: Routes.profile,
        builder: (_, _) => NavBarBackdrop(child: const MyProfileScreen()),
      ),
      GoRoute(
        path: '/requests',
        builder: (_, _) => NavBarBackdrop(child: const RequestsScreen()),
      ),
      GoRoute(
        path: '/match/:mode',
        builder: (_, state) =>
            NavBarBackdrop(child: MatchScreen(mode: state.pathParameters['mode'] == 'tags' ? MatchMode.tags : MatchMode.vibe)),
      ),
      // AN-02/AN-04: the Chat tab from a widget or an app shortcut.
      GoRoute(path: '/chats', builder: (_, _) => const OpenHomeSection(HomeSection.chat)),
      GoRoute(
        path: '/chats/:id',
        builder: (_, state) => NavBarBackdrop(child: ConversationScreen(
            chatId: state.pathParameters['id']!,
            sendFlame: state.uri.queryParameters['send'] == 'flame',
          ),
        ),
      ),
      GoRoute(
        path: createPostRoute,
        builder: (_, _) => NavBarBackdrop(child: const CreatePostScreen()),
      ),
      GoRoute(
        path: '/posts/:id',
        builder: (_, state) => NavBarBackdrop(child: PostDetailScreen(postId: state.pathParameters['id']!)),
      ),
      GoRoute(
        path: exploreSearchRoute,
        builder: (_, _) => NavBarBackdrop(child: const ExploreSearchScreen()),
      ),
      GoRoute(
        path: '/hashtags/:tag',
        builder: (context, state) => NavBarBackdrop(
          child: PostListScreen(
            source: HashtagSource(state.pathParameters['tag']!),
            title: '#${state.pathParameters['tag']}',
            emptyText: 'hashtag-none',
          ),
        ),
      ),
      GoRoute(
        path: savedRoute,
        builder: (context, _) => NavBarBackdrop(
          child: PostListScreen(source: const SavedSource(), title: context.t('saved.title'), emptyText: 'saved-none'),
        ),
      ),
      // S07: from lists by ID, from share links (vibra.zgram.org/u/{username}) by username.
      GoRoute(
        path: '/users/:id',
        builder: (_, state) => NavBarBackdrop(
          child: UserProfileScreen(userId: state.pathParameters['id'], via: state.uri.queryParameters['via']),
        ),
      ),
      GoRoute(
        path: '/users/:id/posts',
        builder: (context, state) => NavBarBackdrop(
          child: PostListScreen(
            source: UserPostsSource(state.pathParameters['id']!),
            title: context.t('userProfile.posts'),
            emptyText: 'userposts-none',
          ),
        ),
      ),
      GoRoute(
        path: '/users/:id/followers',
        builder: (_, state) => NavBarBackdrop(
          child: FollowsScreen(userId: state.pathParameters['id']!, kind: FollowListKind.followers),
        ),
      ),
      GoRoute(
        path: '/users/:id/following',
        builder: (_, state) => NavBarBackdrop(
          child: FollowsScreen(userId: state.pathParameters['id']!, kind: FollowListKind.following),
        ),
      ),
      GoRoute(
        path: '/u/:handle',
        builder: (_, state) => NavBarBackdrop(child: UserProfileScreen(handle: state.pathParameters['handle'])),
      ),
      GoRoute(
        path: notificationsRoute,
        builder: (_, _) => NavBarBackdrop(child: const NotificationsScreen()),
      ),
      GoRoute(
        path: notificationSettingsRoute,
        builder: (_, _) => NavBarBackdrop(child: const NotificationSettingsScreen()),
      ),
      GoRoute(
        path: settingsRoute,
        builder: (_, _) => NavBarBackdrop(child: const SettingsScreen()),
      ),
      GoRoute(
        path: privacyRoute,
        builder: (_, _) => NavBarBackdrop(child: const PrivacyScreen()),
      ),
      GoRoute(
        path: blockListRoute,
        builder: (_, _) => NavBarBackdrop(child: const BlockListScreen()),
      ),
      GoRoute(
        path: accountRoute,
        builder: (_, _) => NavBarBackdrop(child: const AccountScreen()),
      ),
      GoRoute(
        path: verificationRoute,
        builder: (_, _) => NavBarBackdrop(child: const VerificationScreen()),
      ),
      GoRoute(
        path: helpRoute,
        builder: (_, _) => NavBarBackdrop(child: const HelpScreen()),
      ),
      GoRoute(
        path: languageRoute,
        builder: (_, _) => NavBarBackdrop(child: const LanguageScreen()),
      ),
      GoRoute(
        path: appearanceRoute,
        builder: (_, _) => NavBarBackdrop(child: const AppearanceScreen()),
      ),
      GoRoute(
        path: contactRoute,
        builder: (_, _) => NavBarBackdrop(child: const ContactScreen()),
      ),
      GoRoute(
        path: ticketsRoute,
        builder: (_, _) => NavBarBackdrop(child: const TicketsScreen()),
      ),
      GoRoute(
        path: '/help/tickets/:id',
        builder: (_, s) => NavBarBackdrop(child: TicketScreen(id: s.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/help/articles/:id',
        builder: (_, s) => NavBarBackdrop(child: ArticleScreen(id: int.parse(s.pathParameters['id']!))),
      ),
      GoRoute(
        path: '/pages/:key',
        builder: (_, s) => NavBarBackdrop(child: PageScreen(pageKey: s.pathParameters['key']!)),
      ),
      GoRoute(
        path: achievementsRoute,
        builder: (_, _) => NavBarBackdrop(child: const AchievementsScreen()),
      ),
      GoRoute(
        path: '/profile/visitors',
        builder: (_, _) => NavBarBackdrop(child: const VisitorsScreen(kind: VisitsKind.viewedMe)),
      ),
      GoRoute(
        path: '/profile/views',
        builder: (_, _) => NavBarBackdrop(child: const VisitorsScreen(kind: VisitsKind.myViews)),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (_, _) => NavBarBackdrop(child: const EditProfileScreen()),
      ),
      GoRoute(
        path: '/profile/tags',
        builder: (_, _) => NavBarBackdrop(child: const MyTagsScreen()),
      ),
      GoRoute(
        path: '/profile/tags/:category',
        builder: (_, state) => NavBarBackdrop(child: CategoryTagsScreen(categoryKey: state.pathParameters['category']!)),
      ),
      // Onboarding steps slide in softly from the right and fade (one flow, not separate screens).
      GoRoute(
        path: '${Routes.onboardingPrefix}/:step',
        // On iPhone the steps use the standard slide, so they can be swiped back like any screen.
        pageBuilder: (context, state) => isApple(context)
            ? MaterialPage<void>(
                key: state.pageKey,
                child: OnboardingPage(step: state.pathParameters['step']!),
              )
            : CustomTransitionPage(
                key: state.pageKey,
                transitionDuration: const Duration(milliseconds: 420),
                reverseTransitionDuration: const Duration(milliseconds: 300),
                child: NavBarBackdrop(child: OnboardingPage(step: state.pathParameters['step']!)),
                transitionsBuilder: (_, animation, _, child) {
                  final t = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
                  return FadeTransition(
                    opacity: t,
                    child: SlideTransition(
                      position: t.drive(Tween(begin: const Offset(.12, 0), end: Offset.zero)),
                      child: child,
                    ),
                  );
                },
              ),
      ),
      if (isDev)
        GoRoute(
          path: Routes.devMedia,
          builder: (_, _) => NavBarBackdrop(child: const MediaUploadTestScreen()),
        ),
      if (isDev)
        GoRoute(
          path: Routes.devPush,
          builder: (_, _) => NavBarBackdrop(child: const PushTestScreen()),
        ),
      if (isDev)
        GoRoute(
          path: Routes.devSession,
          builder: (_, _) => NavBarBackdrop(child: const SessionTestScreen()),
        ),
      if (isDev)
        GoRoute(
          path: Routes.devGallery,
          builder: (_, _) => NavBarBackdrop(child: const ComponentGallery()),
        ),
      if (isDev)
        GoRoute(
          path: Routes.devLocation,
          builder: (_, _) => NavBarBackdrop(child: const LocationTestScreen()),
        ),
    ],
  );
  // Analytics screen views, by route pattern (/chats/:id).
  void track() => Telemetry.screen(screenOf(router.routerDelegate.currentConfiguration));

  router.routerDelegate.addListener(track);
  ref.onDispose(() => router.routerDelegate.removeListener(track));
  return router;
});

/// The route pattern of the screen on top: a pushed route (context.push) sits on top of the base one.
@visibleForTesting
String screenOf(RouteMatchList matches) {
  if (matches.isEmpty) return '';
  final top = matches.last;
  return top is ImperativeRouteMatch ? screenOf(top.matches) : matches.fullPath;
}
