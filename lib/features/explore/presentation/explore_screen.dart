// S08 · Explore (prototype `explore`): "Stories from everywhere" over the title, the For You /
// Following / Latest segment, the "What's on your mind?" card and the posts, with the + button for
// S09. Each tab opens from Drift at once, refreshes when shown and on pull, and loads the next page
// near the end. The bell (E-10) and the challenge hashtags (E-06) come with their tickets.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_card.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../avatar/vibra_avatar.dart';
import '../../profile/data/me_controller.dart';
import '../data/posts_controller.dart';
import 'post_card.dart';

const createPostRoute = '/explore/new';
const savedRoute = '/saved';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  FeedTab _tab = FeedTab.forYou;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final source = FeedSource(_tab);
    final async = ref.watch(postListProvider(source));
    final s = async.value;
    final me = ref.watch(meProvider).value?.me;

    final List<Widget> posts;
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
      posts = [const EmptyState('feed-none', key: Key('feed-empty'))];
    } else {
      posts = [
        for (final p in s.items) PostCard(key: ValueKey('card-${p.id}'), post: p),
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
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: () => ref.read(postListProvider(source).notifier).refresh(),
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.extentAfter < 800) ref.read(postListProvider(source).notifier).loadMore();
                  return false;
                },
                child: ListView(
                  key: const Key('explore-list'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 110),
                  children: [
                    // .top
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.t('explore.subtitle'), style: VibraType.bodySmall.copyWith(color: c.muted)),
                          Text(context.t('explore.title'), style: VibraType.titleLarge.copyWith(color: c.ink)),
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
                        selected: _tab,
                        onChanged: (t) => setState(() => _tab = t),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // .composer-card
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: VibraCard(
                        key: const Key('composer-card'),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        onTap: () => context.push(createPostRoute),
                        child: Row(
                          children: [
                            if (me != null)
                              VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 40)
                            else
                              const SizedBox(width: 40, height: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                context.t('explore.whatsOnYourMind'),
                                style: VibraType.body.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                              ),
                            ),
                            VIcon(VIcons.image, size: 22, color: c.primary),
                          ],
                        ),
                      ),
                    ),
                    ...posts,
                  ],
                ),
              ),
            ),
            // .fab
            Positioned(
              right: 18,
              bottom: 18,
              child: Semantics(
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
          ],
        ),
      ),
    );
  }
}
