// The signed-in home (D-04): the bottom tab bar over Discover (S06, first tab) and My profile (S14).
// Explore and Chat join the bar with their tickets. The Profile tab shows your avatar and the
// new-visitor count (E-07). Both tabs stay alive, so switching back keeps the scroll position.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_tab_bar.dart';
import '../avatar/vibra_avatar.dart';
import '../discover/presentation/discover_screen.dart';
import '../profile/data/me_controller.dart';
import '../profile/presentation/my_profile_screen.dart';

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
    final tab = ref.watch(homeTabProvider);
    final me = ref.watch(meProvider).value?.me;
    return Scaffold(
      backgroundColor: c.bg,
      body: IndexedStack(index: tab, children: const [DiscoverScreen(), MyProfileScreen()]),
      bottomNavigationBar: VibraTabBar(
        currentIndex: tab,
        onTap: ref.read(homeTabProvider.notifier).select,
        tabs: [
          VibraTab(label: context.t('tab.home'), icon: const VIcon(VIcons.home, size: 23)),
          VibraTab(
            label: context.t('tab.profile'),
            icon: me == null ? const VIcon(VIcons.user, size: 23) : VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 26),
            badge: (me?.newVisitors ?? 0) > 0 ? me!.newVisitors : null,
          ),
        ],
      ),
    );
  }
}
