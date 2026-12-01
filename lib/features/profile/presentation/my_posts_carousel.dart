// My posts on the profile as a swipe carousel: one big rounded card per post (its first photo, or the
// brand gradient for a text post) with a glass like button, the time, the text, likes and comments over
// a shade, and a "See more" bar with a round arrow that opens the post (S10). The next card peeks in;
// the rest of the posts load as you swipe near the end.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/time_ago.dart';
import '../../../core/media/media_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../explore/data/posts_controller.dart';
import '../../explore/presentation/post_card.dart';

class MyPostsCarousel extends StatefulWidget {
  const MyPostsCarousel({super.key, required this.posts, required this.hasMore, required this.onLoadMore});
  final List<Post> posts;
  final bool hasMore;
  final VoidCallback onLoadMore;

  static const height = 400.0;

  @override
  State<MyPostsCarousel> createState() => _MyPostsCarouselState();
}

class _MyPostsCarouselState extends State<MyPostsCarousel> {
  final _controller = PageController(viewportFraction: .84);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final posts = widget.posts;
    if (posts.length == 1) {
      // Nothing to swipe to: the one card takes the full width.
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: SizedBox(
          height: MyPostsCarousel.height - 12,
          child: _PostSlide(key: ValueKey('mine-${posts.first.id}'), post: posts.first),
        ),
      );
    }
    return SizedBox(
      height: MyPostsCarousel.height,
      child: PageView.builder(
        key: const Key('my-posts-carousel'),
        controller: _controller,
        padEnds: false,
        itemCount: posts.length,
        onPageChanged: (i) {
          if (widget.hasMore && i >= posts.length - 2) widget.onLoadMore();
        },
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.only(left: i == 0 ? 20 : 6, right: i == posts.length - 1 ? 20 : 6, bottom: 12),
          child: _PostSlide(key: ValueKey('mine-${posts[i].id}'), post: posts[i]),
        ),
      ),
    );
  }
}

class _PostSlide extends ConsumerWidget {
  const _PostSlide({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // A like made this session (on any screen) shows here too.
    final p = ref.watch(postOverridesProvider)[post.id] ?? post;
    final photo = p.media.isEmpty ? null : p.media.first;
    final text = p.text?.trim() ?? '';
    void open() => context.push(postRoute(p.id));
    final onPhoto = c.onPrimary;

    return GestureDetector(
      onTap: open,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: photo == null ? AppColors.gradient : null,
          boxShadow: [
            BoxShadow(
              color: c.shadow.withValues(alpha: c.shadow.a * 2),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photo != null) MediaImage(key: Key('mine-photo-${photo.id}'), mediaId: photo.id, url: photo.url),
            if (photo != null)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [.35, 1],
                    colors: [AppColors.postCardScrimClear, AppColors.postCardScrim],
                  ),
                ),
              ),
            // Glass like button, top right.
            Positioned(
              top: 14,
              right: 14,
              child: Semantics(
                button: true,
                label: context.t(p.liked ? 'posts.unlike' : 'posts.like'),
                excludeSemantics: true,
                child: GestureDetector(
                  key: Key('mine-like-${p.id}'),
                  onTap: () async {
                    try {
                      await ref.read(postOverridesProvider.notifier).like(p);
                    } on ApiException catch (_) {
                      if (context.mounted) VibraToast.show(context, context.t('posts.actionError'));
                    }
                  },
                  child: Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.postCardGlass,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.postCardGlass),
                    ),
                    child: VIcon(p.liked ? VIcons.heartF : VIcons.heart, size: 20, color: onPhoto),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timeAgo(L10nScope.of(context), p.createdAt, DateTime.now()),
                    style: VibraType.bodySmall.copyWith(color: onPhoto.withValues(alpha: .85)),
                  ),
                  if (text.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      text,
                      maxLines: photo == null ? 6 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: (photo == null ? VibraType.titleSmall : VibraType.headline).copyWith(color: onPhoto),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      VIcon(VIcons.heart, size: 16, color: onPhoto),
                      const SizedBox(width: 4),
                      Text(
                        '${p.likeCount}',
                        style: VibraType.bodySmall.copyWith(color: onPhoto, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 14),
                      VIcon(VIcons.comment, size: 16, color: onPhoto),
                      const SizedBox(width: 4),
                      Text(
                        '${p.commentCount}',
                        style: VibraType.bodySmall.copyWith(color: onPhoto, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // "See more" bar with the round arrow.
                  Container(
                    key: Key('mine-open-${p.id}'),
                    height: 56,
                    padding: const EdgeInsets.only(left: 20, right: 6),
                    decoration: BoxDecoration(color: AppColors.postCardBar, borderRadius: BorderRadius.circular(28)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.t('profile.seeMore'),
                            textAlign: TextAlign.center,
                            style: VibraType.label.copyWith(color: onPhoto),
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: c.card, shape: BoxShape.circle),
                          child: VIcon(VIcons.chev, size: 20, color: c.ink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
