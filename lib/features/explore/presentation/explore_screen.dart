// S08 · Explore (prototype `explore`): "Stories from everywhere" over the title, the For You /
// Following / Latest segment, the "What's on your mind?" card and the posts, with the + button for
// S09. Each tab opens from Drift at once, refreshes when shown and on pull, and loads the next page
// near the end. Challenges running now (E-06) are pinned above the composer: the first pinned one as a
// banner, all of them as #chips; each opens its hashtag. The bell comes with E-10.
import '../../../core/providers.dart';
import '../../ads/ad_placement.dart';
import '../../ads/ad_widgets.dart';
import '../../ads/ads_controller.dart';
import '../../../core/auth/session.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/vibra_scroll_list.dart';
import '../../../core/ui/scroll_fab.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_card.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../profile/presentation/my_avatar.dart';
import '../data/posts_controller.dart';
import '../../notifications/notifications_screen.dart';
import 'explore_search_screen.dart';
import 'post_card.dart';
import '../../../core/ui/icon_text.dart';
import '../../../core/ui/vibra_round_button.dart';
import '../../home/live_sync.dart';
import '../../announcements/announcements.dart';
import '../../../core/api/generated/vibra_api.dart' show ActiveChallengesItemsItem, HashtagCount, MeAnnouncementsItemSlot;
import '../../../core/ui/entrance.dart';

const createPostRoute = '/explore/new';
const savedRoute = '/saved';

/// The Explore segment on screen (For You, Following, Latest); kept while Home is up.
class ExploreTab extends Notifier<FeedTab> {
  @override
  FeedTab build() {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    return FeedTab.forYou;
  }

  void select(FeedTab t) => state = t;
}

final exploreTabProvider = NotifierProvider<ExploreTab, FeedTab>(ExploreTab.new);

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final adsOn = ref.watch(adsControllerProvider.select((a) => a.on));
    ref.watch(configProvider.select((v) => v.value?.config.ads));
    final adEvery = ref.read(adsControllerProvider.notifier).nativeEvery(AdPlacement.nativeFeed);
    final tab = ref.watch(exploreTabProvider);
    final source = FeedSource(tab);
    final async = ref.watch(postListProvider(source));
    final s = async.value;

    final List<Widget> posts;
    Widget? empty;
    if (s == null) {
      posts = [
        Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: async.hasError
                ? Column(
                    children: [
                      Text(
                        context.t('explore.loadError'),
                        textAlign: TextAlign.center,
                        style: VibraType.body.copyWith(color: c.muted),
                      ),
                      const SizedBox(height: 12),
                      VibraButton(
                        label: context.t('common.retry'),
                        variant: VibraButtonVariant.ghost,
                        expand: false,
                        onPressed: () => ref.invalidate(postListProvider(source)),
                      ),
                    ],
                  )
                : const VibraLoader(),
          ),
        ),
      ];
    } else if (s.items.isEmpty) {
      posts = [];
      empty = const EmptyState('feed-none', key: Key('feed-empty'));
    } else {
      posts = [
        for (final (i, p) in s.items.indexed) ...[
          Entrance(
            index: i,
            child: PostCard(key: ValueKey('card-${p.id}'), post: p),
          ),
          // Ads: a native card every ads.nativeEvery posts.
          if (adsOn && (i + 1) % adEvery == 0 && i + 1 < s.items.length)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: AdNative(AdPlacement.nativeFeed, key: ValueKey('ad-feed-$i')),
            ),
        ],
        if (s.loadingMore)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: VibraLoader()),
          ),
      ];
    }

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        // The create button shows once the composer card has scrolled off, and steps aside while
        // reading down the feed.
        child: ScrollFab(
          showAfter: 220,
          body: RefreshIndicator(
            onRefresh: () {
              ref.invalidate(challengesProvider);
              ref.invalidate(trendingHashtagsProvider);
              return ref.read(postListProvider(source).notifier).refresh();
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.extentAfter < 800) ref.read(postListProvider(source).notifier).loadMore();
                return false;
              },
              child: EntranceGroup(
                resetOn: (source, s == null),
                child: VibraScrollList(
                  key: const Key('explore-list'),
                  bottom: 110,
                  empty: empty,
                  children: [
                    // .top (with the bell, S-05)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(context.t('explore.subtitle'), style: VibraType.bodySmall.copyWith(color: c.muted)),
                                Text(context.t('explore.title'), style: VibraType.titleLarge.copyWith(color: c.ink)),
                              ],
                            ),
                          ),
                          VibraRoundButton(
                            key: const Key('explore-search'),
                            icon: VIcons.search,
                            label: context.t('explore.search'),
                            onTap: () => context.push(exploreSearchRoute),
                          ),
                          const SizedBox(width: 10),
                          const BellButton(),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: VibraSegment<FeedTab>(
                        key: const Key('feed-tabs'),
                        options: [
                          (FeedTab.forYou, context.t('explore.forYou')),
                          (FeedTab.following, context.t('explore.following')),
                          (FeedTab.latest, context.t('explore.latest')),
                        ],
                        selected: tab,
                        onChanged: (t) {
                          ref.read(exploreTabProvider.notifier).select(t);
                          // A segment loaded earlier refreshes when shown again.
                          ref.read(liveSyncProvider).posts(FeedSource(t));
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _Challenges(),
                    const _TrendingTags(),
                    // .composer-card
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: VibraCard(
                        key: const Key('composer-card'),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        onTap: () => context.push(createPostRoute),
                        child: Row(
                          children: [
                            const MyAvatar(size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                context.t('explore.whatsOnYourMind'),
                                style: VibraType.body.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                              ),
                            ),
                            VIcon(VIcons.attach, size: 22, color: c.primary),
                          ],
                        ),
                      ),
                    ),
                    // H-06: the Explore banner slot.
                    const AnnouncementBanner(MeAnnouncementsItemSlot.explore),
                    ...posts,
                  ],
                ),
              ),
            ),
          ),
          // .fab
          fab: Semantics(
            button: true,
            label: context.t('explore.create'),
            child: GestureDetector(
              key: const Key('create-post'),
              onTap: () => context.push(createPostRoute),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: AppColors.gradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [AppColors.vibeFabShadow],
                ),
                alignment: Alignment.center,
                child: VIcon(VIcons.plus, size: 28, color: c.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The hashtags most people post with lately, as #chips (a running challenge's tag is shown above).
class _TrendingTags extends ConsumerWidget {
  const _TrendingTags();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final challenges = {for (final ch in ref.watch(challengesProvider).value ?? const <ActiveChallengesItemsItem>[]) ch.tag};
    final items = [
      for (final t in ref.watch(trendingHashtagsProvider).value ?? const <HashtagCount>[])
        if (!challenges.contains(t.tag)) t,
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return VibraChipRow(
      key: const Key('trending-tags'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 2),
          child: Center(
            child: IconText(VIcons.flame, context.t('explore.trending'), style: VibraType.label.copyWith(color: c.muted)),
          ),
        ),
        for (final t in items) VibraChip(key: Key('trending-${t.tag}'), label: '#${t.tag}', onTap: () => context.push(hashtagRoute(t.tag))),
      ],
    );
  }
}

/// E-06: the pinned challenge's banner and the running challenges' #chips (nothing when none run).
class _Challenges extends ConsumerWidget {
  const _Challenges();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final items = ref.watch(challengesProvider).value ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    final pinned = items.where((x) => x.pinned).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pinned != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Material(
              color: c.lav,
              borderRadius: BorderRadius.circular(kVibraRadius),
              child: InkWell(
                key: Key('challenge-banner-${pinned.tag}'),
                borderRadius: BorderRadius.circular(kVibraRadius),
                onTap: () => context.push(hashtagRoute(pinned.tag)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      const VIcon(VIcons.trophy, size: 26, color: AppColors.achievementIcon),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('#${pinned.tag}', style: VibraType.bodyStrong.copyWith(color: c.primary)),
                            Text(pinned.banner, style: VibraType.bodySmall.copyWith(color: c.ink)),
                          ],
                        ),
                      ),
                      VIcon(VIcons.chev, size: 20, color: c.primary),
                    ],
                  ),
                ),
              ),
            ),
          ),
        VibraChipRow(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            for (final ch in items)
              VibraChip(
                key: Key('challenge-chip-${ch.tag}'),
                label: '#${ch.tag}',
                selected: false,
                onTap: () => context.push(hashtagRoute(ch.tag)),
              ),
          ],
        ),
      ],
    );
  }
}
