// The signed-in home (D-04): the bottom tab dock over Discover (S06, first tab) and My profile (S14).
// Switching tabs fades the new page in with a small rise.
// Explore (E-04) and Chat (C-03) show while their feature flags are on; Chat's badge counts unread
// chats plus requests. The Profile tab shows your avatar and the
// new-visitor count (E-07). Both tabs stay alive, so switching back keeps the scroll position.
import 'dart:async';
import '../../core/realtime/realtime_manager.dart';
import '../ads/ads_controller.dart';
import '../../core/auth/session.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/analytics/analytics.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_tab_bar.dart';
import '../../core/providers.dart';
import '../chats/data/chats_controller.dart';
import '../chats/data/outbox.dart';
import '../chats/presentation/chat_list_screen.dart';
import '../discover/presentation/discover_screen.dart';
import '../explore/presentation/explore_screen.dart';
import '../profile/data/me_controller.dart';
import '../profile/presentation/my_avatar.dart';
import '../profile/presentation/my_profile_screen.dart';
import '../help/about_and_legal.dart';
import '../announcements/announcements.dart';
import '../live/home_widgets.dart';
import '../live/live_activities.dart';
import 'live_sync.dart';

class HomeTab extends Notifier<int> {
  @override
  int build() {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    return 0;
  }

  void select(int i) => state = i;
}

final homeTabProvider = NotifierProvider<HomeTab, int>(HomeTab.new);

/// AN-02/AN-04: a link to one of Home's tabs (vibra://app/chats from a widget or an app shortcut).
/// Selects the tab, then shows Home.
class OpenHomeSection extends ConsumerStatefulWidget {
  const OpenHomeSection(this.section, {super.key});
  final HomeSection section;

  @override
  ConsumerState<OpenHomeSection> createState() => _OpenHomeSectionState();
}

class _OpenHomeSectionState extends ConsumerState<OpenHomeSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final features = ref.read(configProvider).value?.config.features ?? const {};
      final sections = [
        HomeSection.discover,
        if (features['explore'] ?? true) HomeSection.explore,
        if (features['chat'] ?? true) HomeSection.chat,
        HomeSection.profile,
      ];
      final i = sections.indexOf(widget.section);
      if (i >= 0) {
        ref.read(homeTabProvider.notifier).select(i);
        ref.read(liveSyncProvider).onSection(widget.section);
      }
      context.go('/');
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final newVisitors = ref.watch(meProvider.select((m) => m.value?.me.newVisitors ?? 0));
    final chatOn = ref.watch(configProvider).value?.config.features['chat'] ?? true;
    final exploreOn = ref.watch(configProvider).value?.config.features['explore'] ?? true;
    // The outbox sends what waited (also from before the app closed) as soon as Home is up.
    if (chatOn) ref.watch(outboxProvider);
    // H-05: the analytics batches run while Home is up.
    ref.watch(analyticsRunnerProvider);
    // Fresh data on return to the front and on socket reconnect (live_sync.dart).
    ref.watch(liveSyncRunnerProvider);
    // Ads: consent and AdMob start once ads are on (admin's switch); an app-open ad on return.
    // (start() runs once; later calls return at once.)
    if (ref.watch(adsControllerProvider.select((s) => s.enabled))) {
      Future.microtask(() => ref.read(adsControllerProvider.notifier).start());
    }
    ref.listen(appForegroundProvider, (was, now) {
      if (was == false && now) unawaited(ref.read(adsControllerProvider.notifier).onResume());
    });
    // AN-01: the streak countdown and the match on the lock screen and status bar while away.
    if (chatOn) ref.watch(liveActivitiesProvider);
    // AN-02: today's picks and the chats on the home screen.
    ref.watch(homeWidgetsProvider(chatOn));
    final chatBadge = chatOn ? ref.watch(chatBadgeProvider) : 0;
    final pages = <Widget>[
      const DiscoverScreen(),
      if (exploreOn) const ExploreScreen(),
      if (chatOn) const ChatListScreen(),
      const MyProfileScreen(),
    ];
    final sections = [HomeSection.discover, if (exploreOn) HomeSection.explore, if (chatOn) HomeSection.chat, HomeSection.profile];
    final tab = ref.watch(homeTabProvider).clamp(0, pages.length - 1);
    return LegalGate(
      child: AnnouncementPopupGate(
        child: Scaffold(
          backgroundColor: c.bg,
          // The floating tab bar sits over the content; each tab pads its scroll end by the bar's height.
          extendBody: true,
          body: IndexedStack(
            index: tab,
            children: [for (final (i, page) in pages.indexed) _TabPage(active: i == tab, child: page)],
          ),
          bottomNavigationBar: VibraTabBar(
            currentIndex: tab,
            onTap: (i) {
              ref.read(homeTabProvider.notifier).select(i);
              // The tab shown now refreshes what may have changed since it was last on screen.
              ref.read(liveSyncProvider).onSection(sections[i.clamp(0, sections.length - 1)]);
              // H-05: a key screen view (the tab's name).
              final names = ['home', if (exploreOn) 'explore', if (chatOn) 'chat', 'profile'];
              ref.read(analyticsProvider).track('screen.view', {'screen': names[i.clamp(0, names.length - 1)]});
            },
            tabs: [
              VibraTab(label: context.t('tab.home'), icon: const VIcon(VIcons.home, size: 23)),
              if (exploreOn) VibraTab(label: context.t('tab.explore'), icon: const VIcon(VIcons.compass, size: 23)),
              if (chatOn)
                VibraTab(label: context.t('tab.chat'), icon: const VIcon(VIcons.chat, size: 23), badge: chatBadge > 0 ? chatBadge : null),
              VibraTab(
                label: context.t('tab.profile'),
                icon: const MyAvatar(size: 26, placeholder: VIcon(VIcons.user, size: 23)),
                badge: newVisitors > 0 ? newVisitors : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tab's page: kept alive by the IndexedStack, and eased in (fade and a 14 px rise) each time it
/// becomes the visible tab.
class _TabPage extends StatefulWidget {
  const _TabPage({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<_TabPage> createState() => _TabPageState();
}

class _TabPageState extends State<_TabPage> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 360), value: 1);
  late final _t = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(_TabPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _t,
    child: SlideTransition(
      position: _t.drive(Tween(begin: const Offset(0, .018), end: Offset.zero)),
      child: widget.child,
    ),
  );
}
