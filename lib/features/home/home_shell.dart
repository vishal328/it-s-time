// The signed-in home (D-04): the bottom tab bar over Discover (S06, first tab) and My profile (S14).
// Explore (E-04) and Chat (C-03) show while their feature flags are on; Chat's badge counts unread
// chats plus requests. The Profile tab shows your avatar and the
// new-visitor count (E-07). Both tabs stay alive, so switching back keeps the scroll position.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_tab_bar.dart';
import '../../core/providers.dart';
import '../avatar/vibra_avatar.dart';
import '../chats/data/chats_controller.dart';
import '../chats/data/outbox.dart';
import '../chats/presentation/chat_list_screen.dart';
import '../discover/presentation/discover_screen.dart';
import '../explore/presentation/explore_screen.dart';
import '../profile/data/me_controller.dart';
import '../profile/presentation/my_profile_screen.dart';
import '../help/about_and_legal.dart';
import '../announcements/announcements.dart';

class HomeTab extends Notifier<int> {
  @override
  int build() => 0;

  void select(int i) => state = i;
}

final homeTabProvider = NotifierProvider<HomeTab, int>(HomeTab.new);

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final me = ref.watch(meProvider).value?.me;
    final chatOn = ref.watch(configProvider).value?.config.features['chat'] ?? true;
    final exploreOn = ref.watch(configProvider).value?.config.features['explore'] ?? true;
    // The outbox sends what waited (also from before the app closed) as soon as Home is up.
    if (chatOn) ref.watch(outboxProvider);
    // H-05: the analytics batches run while Home is up.
    ref.watch(analyticsRunnerProvider);
    final chatBadge = chatOn ? ref.watch(chatBadgeProvider) : 0;
    final pages = <Widget>[
      const DiscoverScreen(),
      if (exploreOn) const ExploreScreen(),
      if (chatOn) const ChatListScreen(),
      const MyProfileScreen(),
    ];
    final tab = ref.watch(homeTabProvider).clamp(0, pages.length - 1);
    return LegalGate(
      child: AnnouncementPopupGate(
        child: Scaffold(
          backgroundColor: c.bg,
          // The floating tab bar sits over the content; each tab pads its scroll end by the bar's height.
          extendBody: true,
          body: IndexedStack(index: tab, children: pages),
          bottomNavigationBar: VibraTabBar(
            currentIndex: tab,
            onTap: (i) {
              ref.read(homeTabProvider.notifier).select(i);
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
                icon: me == null ? const VIcon(VIcons.user, size: 23) : VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 26),
                badge: (me?.newVisitors ?? 0) > 0 ? me!.newVisitors : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
