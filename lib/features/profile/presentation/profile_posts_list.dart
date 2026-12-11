// A profile's posts as a list of full post cards (the same card as the Explore feed: author, text,
// photos, like, comment and save), newest first, as a sliver for the profile's Posts tab.
// - Your own list starts with a "Create post" row.
// - While the first page loads, two grey cards breathe in its place; the next page loads as the last
//   card comes into view. Tapping a card opens the post (S10).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_motion.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/entrance.dart';
import '../../../core/ui/pressable.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../explore/data/posts_controller.dart';
import '../../explore/presentation/explore_screen.dart' show createPostRoute;
import '../../explore/presentation/post_card.dart';

class ProfilePostsList extends ConsumerWidget {
  const ProfilePostsList({super.key, required this.userId, required this.isMe});
  final String userId;

  /// Your own profile: the "Create post" row first, and its own empty state.
  final bool isMe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = UserPostsSource(userId);
    final s = ref.watch(postListProvider(source)).value;
    if (s == null) {
      return SliverList.list(key: const Key('profile-posts-loading'), children: const [_LoadingCard(), _LoadingCard()]);
    }
    if (s.items.isEmpty) {
      return SliverToBoxAdapter(
        child: isMe
            ? EmptyState(
                'myposts-none',
                key: const Key('myposts-empty'),
                action: VibraButton(
                  key: const Key('myposts-create'),
                  label: context.t('explore.create'),
                  variant: VibraButtonVariant.gradient,
                  expand: false,
                  icon: const VIcon(VIcons.plus, size: 18),
                  onPressed: () => context.push(createPostRoute),
                ),
              )
            : const EmptyState('feed-none', key: Key('user-posts-empty'), textId: 'userposts-none'),
      );
    }
    final posts = s.items;
    final lead = isMe ? 1 : 0;
    return EntranceGroup(
      child: SliverList.builder(
        key: const Key('profile-posts-list'),
        itemCount: posts.length + lead + (s.loadingMore ? 1 : 0),
        itemBuilder: (context, i) {
          if (isMe && i == 0) return const _CreateRow();
          final p = i - lead;
          if (p >= posts.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: VibraLoader()),
            );
          }
          if (s.hasMore && p == posts.length - 1) {
            // The last card is being built: fetch the next page (the controller ignores repeats).
            WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(postListProvider(source).notifier).loadMore());
          }
          return Entrance(
            index: i,
            child: PostCard(key: ValueKey('profile-card-${posts[p].id}'), post: posts[p], showFollow: false, showAuthor: false),
          );
        },
      ),
    );
  }
}

/// Your list's first row: "Create post" with the gradient plus, opening the composer.
class _CreateRow extends StatelessWidget {
  const _CreateRow();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Semantics(
        button: true,
        label: context.t('explore.create'),
        excludeSemantics: true,
        child: Pressable.row(
          child: GestureDetector(
            key: const Key('my-posts-new'),
            onTap: () => context.push(createPostRoute),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: c.lav, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle),
                    child: VIcon(VIcons.plus, size: 18, color: c.onPrimary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.t('explore.create'),
                      style: VibraType.bodyStrong.copyWith(color: c.primaryText, fontWeight: FontWeight.w800),
                    ),
                  ),
                  VIcon(VIcons.chev, size: 18, color: c.subtle),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A grey card that breathes while the first page loads (still under "remove animations").
class _LoadingCard extends StatefulWidget {
  const _LoadingCard();

  @override
  State<_LoadingCard> createState() => _LoadingCardState();
}

class _LoadingCardState extends State<_LoadingCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (VibraMotion.reduced(context)) {
      _c.value = .5;
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(color: c.lav2, borderRadius: BorderRadius.circular(h / 2)),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: FadeTransition(
        opacity: _c.drive(Tween(begin: .45, end: 1.0)),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(22)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: c.lav2, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [bar(110, 12), const SizedBox(height: 6), bar(60, 10)]),
                ],
              ),
              const SizedBox(height: 14),
              bar(double.infinity, 12),
              const SizedBox(height: 8),
              bar(200, 12),
              const SizedBox(height: 14),
              Container(
                height: 160,
                decoration: BoxDecoration(color: c.lav2, borderRadius: BorderRadius.circular(16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
