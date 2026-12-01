// .post (prototype postCard): avatar, name and flag, time, Follow (others' posts), ⋯ (Delete on your
// own), the text with its #hashtags in the primary colour, and the photos (one full width; more
// swipe, with a counter). Like, comment, save and share come with E-05; Report with S-01.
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
import '../../../core/ui/vibra_card.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../../follows/data/follows_controller.dart';
import '../data/posts_controller.dart';

String postRoute(String id) => '/posts/$id';

class PostCard extends ConsumerWidget {
  const PostCard({super.key, required this.post, this.openable = true, this.onDeleted});
  final Post post;

  /// Tapping the card opens S10 (not on S10 itself).
  final bool openable;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final p = post;
    final a = p.author;
    final following = isFollowingNow(ref.watch(followOverridesProvider), a.id, a.following);
    final card = Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: VibraCard(
        key: Key('post-${p.id}'),
        padding: const EdgeInsets.all(14),
        onTap: openable ? () => context.push(postRoute(p.id)) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => p.mine ? null : context.push('/users/${a.id}'),
                  child: VibraAvatar(AvatarConfig.fromJson(a.avatar.toJson()), size: 42),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: p.mine ? context.t('posts.you') : (a.displayName ?? '')),
                            if (a.flag != null && !p.mine) TextSpan(text: ' ${a.flag}', style: VibraType.bodySmall),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VibraType.bodyStrong.copyWith(color: c.ink),
                      ),
                      Text(
                        [
                          timeAgo(L10nScope.of(context), p.createdAt, DateTime.now()),
                          if (p.audience != PostAudience.everyone) context.t('posts.audience.${p.audience.value}'),
                        ].join(' · '),
                        style: VibraType.caption.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ),
                if (!p.mine) ...[_FollowButton(userId: a.id, following: following, loaded: a.following), const SizedBox(width: 4)],
                if (p.mine)
                  IconButton(
                    key: Key('post-more-${p.id}'),
                    tooltip: context.t('posts.more'),
                    onPressed: () => _more(context, ref),
                    icon: VIcon(VIcons.more, size: 20, color: c.muted),
                  ),
              ],
            ),
            if (p.text case final text? when text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text.rich(
                  TextSpan(children: hashtagSpans(text, VibraType.bodyStrong.copyWith(color: c.primary))),
                  style: VibraType.body.copyWith(color: c.ink, height: 1.45),
                ),
              ),
            if (p.media.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _Photos(post: p),
              ),
          ],
        ),
      ),
    );
    return card;
  }

  Future<void> _more(BuildContext context, WidgetRef ref) async {
    final choice = await showVibraSheet<String>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VibraSheetOption(
            key: const Key('post-delete'),
            label: context.t('posts.delete'),
            danger: true,
            onTap: () => Navigator.of(sheet).pop('delete'),
          ),
        ],
      ),
    );
    if (choice != 'delete' || !context.mounted) return;
    try {
      await ref.read(postActionsProvider).delete(post.id);
      if (context.mounted) VibraToast.show(context, context.t('posts.deleted'));
      onDeleted?.call();
    } on ApiException catch (_) {
      if (context.mounted) VibraToast.show(context, context.t('posts.deleteError'));
    }
  }
}

/// [text] with each #hashtag in [tagStyle].
List<InlineSpan> hashtagSpans(String text, TextStyle tagStyle) {
  final out = <InlineSpan>[];
  var at = 0;
  for (final m in RegExp(r'#[\p{L}\p{M}\p{N}_]{1,50}', unicode: true).allMatches(text)) {
    if (m.start > at) out.add(TextSpan(text: text.substring(at, m.start)));
    out.add(TextSpan(text: m.group(0), style: tagStyle));
    at = m.end;
  }
  if (at < text.length) out.add(TextSpan(text: text.substring(at)));
  return out;
}

/// .follow-btn: Follow (lavender) or Following (grey).
class _FollowButton extends ConsumerWidget {
  const _FollowButton({required this.userId, required this.following, required this.loaded});
  final String userId;
  final bool following, loaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Material(
      color: following ? c.followOnBg : c.lav2,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: Key('post-follow-$userId'),
        borderRadius: BorderRadius.circular(10),
        onTap: () async {
          try {
            await ref.read(followOverridesProvider.notifier).setFollowing(userId, follow: !following, was: following);
          } on ApiException catch (_) {
            if (context.mounted) VibraToast.show(context, context.t('posts.followError'));
          }
        },
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Text(
            context.t(following ? 'posts.following' : 'posts.follow'),
            style: VibraType.bodySmall.copyWith(color: following ? c.muted : c.primary, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

/// .ph: one photo full width (4:5 at most), or several to swipe with "1/3".
class _Photos extends StatefulWidget {
  const _Photos({required this.post});
  final Post post;

  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = widget.post.media;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 4 / 5,
        child: media.length == 1
            ? MediaImage(key: Key('post-photo-${media.first.id}'), mediaId: media.first.id, url: media.first.url)
            : Stack(
                children: [
                  PageView(
                    key: Key('post-photos-${widget.post.id}'),
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [for (final m in media) MediaImage(key: Key('post-photo-${m.id}'), mediaId: m.id, url: m.url)],
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: AppColors.photoCounterBg, borderRadius: BorderRadius.circular(10)),
                      child: Text('${_page + 1}/${media.length}', style: VibraType.badge.copyWith(color: c.onPrimary)),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
