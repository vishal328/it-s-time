// .post (prototype postCard): avatar, name and flag, time, Follow (others' posts), ⋯ (Delete on your
// own), the text with its #hashtags in the primary colour, and the photos (one full width; more
// swipe, with a counter). Like, comment, save and share come with E-05; Report post (S-01) in ⋯.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/compact_count.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/time_ago.dart';
import '../../../core/media/media_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_motion.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_card.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/reactions.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../../follows/data/follows_controller.dart';
import '../data/posts_controller.dart';
import 'photo_viewer.dart';
import '../../../core/ui/ui_state.dart';
import '../../profile/data/me_controller.dart';
import '../../safety/safety.dart';
import '../../../core/sound/vibra_sound.dart';

String postRoute(String id) => '/posts/$id';

class PostCard extends ConsumerWidget {
  const PostCard({super.key, required this.post, this.openable = true, this.onDeleted, this.showFollow = true, this.showAuthor = true});
  final Post post;

  /// The author's avatar and name. Off on a profile, where every post is by the person above: the
  /// card starts with just the time and ⋯.
  final bool showAuthor;

  /// The Follow chip on others' posts. Off on a profile, which has its own Follow button above.
  final bool showFollow;

  /// Tapping the card opens S10 (not on S10 itself).
  final bool openable;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // A like or save made this session (on any screen) shows everywhere.
    final p = ref.watch(postOverridesProvider)[post.id] ?? post;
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
                if (showAuthor) ...[
                  GestureDetector(
                    onTap: () => p.mine ? null : context.push('/users/${a.id}'),
                    // Your posts show your avatar as it is now (a post keeps the one you had then).
                    child: VibraAvatar(
                      AvatarConfig.fromJson(
                        (p.mine ? ref.watch(meProvider.select((m) => m.value?.me.avatar)) : null)?.toJson() ?? a.avatar.toJson(),
                      ),
                      size: 42,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showAuthor)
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
                if (!p.mine && showFollow) ...[
                  _FollowButton(userId: a.id, following: following, loaded: a.following),
                  const SizedBox(width: 4),
                ],
                IconButton(
                  key: Key('post-more-${p.id}'),
                  tooltip: context.t('posts.more'),
                  // Without the avatar the row is just the time: keep it slim (still a 40 px target).
                  visualDensity: showAuthor ? null : VisualDensity.compact,
                  onPressed: () => _more(context, ref, p),
                  icon: VIcon(VIcons.more, size: 20, color: c.muted),
                ),
              ],
            ),
            if (p.text case final text? when text.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: showAuthor ? 10 : 2),
                child: _PostText(text: text),
              ),
            if (p.media.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _Photos(post: p),
              ),
            _Actions(post: p, openable: openable),
          ],
        ),
      ),
    );
    return card;
  }

  Future<void> _more(BuildContext context, WidgetRef ref, Post p) async {
    final choice = await showVibraSheet<String>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (p.mine)
            VibraSheetOption(
              key: const Key('post-delete'),
              label: context.t('posts.delete'),
              danger: true,
              onTap: () => Navigator.of(sheet).pop('delete'),
            )
          else ...[
            VibraSheetOption(
              key: const Key('post-save-option'),
              label: context.t(p.saved ? 'posts.unsave' : 'posts.save'),
              onTap: () => Navigator.of(sheet).pop('save'),
            ),
            VibraSheetOption(
              key: const Key('post-not-interested'),
              label: context.t('posts.notInterested'),
              onTap: () => Navigator.of(sheet).pop('not_interested'),
            ),
            VibraSheetOption(key: const Key('post-hide'), label: context.t('posts.hide'), onTap: () => Navigator.of(sheet).pop('hide')),
            VibraSheetOption(
              key: const Key('post-report'),
              label: context.t('report.titlePost'),
              onTap: () => Navigator.of(sheet).pop('report'),
            ),
          ],
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'save') return _save(context, ref, p);
    if (choice == 'report') {
      return showReportSheet(context, ref, title: context.t('report.titlePost'), targetType: ReportBodyTargetType.post, targetId: p.id);
    }
    if (choice == 'hide' || choice == 'not_interested') {
      try {
        await ref.read(postActionsProvider).hide(p.id, notInterested: choice == 'not_interested');
        if (context.mounted) VibraToast.show(context, context.t(choice == 'hide' ? 'posts.hidden' : 'posts.fewerLikeThis'));
        onDeleted?.call();
      } on ApiException catch (_) {
        if (context.mounted) VibraToast.show(context, context.t('posts.actionError'));
      }
      return;
    }
    if (choice != 'delete') return;
    try {
      await ref.read(postActionsProvider).delete(post.id);
      if (context.mounted) VibraToast.show(context, context.t('posts.deleted'));
      onDeleted?.call();
    } on ApiException catch (_) {
      if (context.mounted) VibraToast.show(context, context.t('posts.deleteError'));
    }
  }
}

Future<void> _save(BuildContext context, WidgetRef ref, Post p) async {
  try {
    final saving = !p.saved;
    await ref.read(postOverridesProvider.notifier).save(p);
    if (context.mounted) {
      VibraToast.show(context, context.t(saving ? 'posts.saved' : 'posts.unsaved'), icon: saving ? VIcons.save : null);
    }
  } on ApiException catch (_) {
    if (context.mounted) VibraToast.show(context, context.t('posts.actionError'));
  }
}

String hashtagRoute(String tag) => '/hashtags/${Uri.encodeComponent(tag.toLowerCase())}';

/// [text] with each #hashtag in [tagStyle]; [onTag] makes them tappable (one recognizer each).
List<InlineSpan> hashtagSpans(String text, TextStyle tagStyle, {GestureRecognizer Function(String tag)? onTag}) {
  final out = <InlineSpan>[];
  var at = 0;
  for (final m in RegExp(r'#[\p{L}\p{M}\p{N}_]{1,50}', unicode: true).allMatches(text)) {
    if (m.start > at) out.add(TextSpan(text: text.substring(at, m.start)));
    out.add(TextSpan(text: m.group(0), style: tagStyle, recognizer: onTag?.call(m.group(0)!.substring(1))));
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

/// .ph: one photo full width (4:5 at most), or several to swipe with "1/3" and dots under them.
class _Photos extends ConsumerStatefulWidget {
  const _Photos({required this.post});
  final Post post;

  @override
  ConsumerState<_Photos> createState() => _PhotosState();
}

class _PhotosState extends ConsumerState<_Photos> with UiStateMixin {
  int _page = 0;

  /// Counts double-taps: each one plays the heart once (the key restarts its animation).
  int _burst = 0;

  /// Double-tap likes (never unlikes, as everywhere else people double-tap a photo) with a heart burst.
  Future<void> _doubleTap() async {
    Feel.pop();
    if (!VibraMotion.reduced(context)) ui.update(() => _burst++);
    final p = ref.read(postOverridesProvider)[widget.post.id] ?? widget.post;
    if (p.liked) return;
    try {
      await ref.read(postOverridesProvider.notifier).like(p);
    } on ApiException catch (_) {
      if (mounted) VibraToast.show(context, context.t('posts.actionError'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = widget.post.media;
    final frame = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 4 / 5,
        child: media.length == 1
            ? MediaImage(key: Key('post-photo-${media.first.id}'), mediaId: media.first.id, url: media.first.url)
            : Stack(
                children: [
                  PageView(
                    key: Key('post-photos-${widget.post.id}'),
                    onPageChanged: (i) => ui.update(() => _page = i),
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
    final photos = GestureDetector(
      key: Key('post-photo-tap-${widget.post.id}'),
      // A tap opens the photos full screen (whole, zoomable); a double-tap likes.
      onTap: () => openPhotoViewer(context, media, _page),
      onDoubleTap: _doubleTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          frame,
          if (_burst > 0)
            IgnorePointer(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(_burst),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 750),
                builder: (context, t, child) => Opacity(
                  // Pops in, holds, then fades out.
                  opacity: t < .7 ? 1 : (1 - t) / .3,
                  child: Transform.scale(scale: VibraMotion.springBack.transform((t / .35).clamp(0.0, 1.0)), child: child),
                ),
                child: VIcon(VIcons.heartF, key: const Key('post-like-burst'), size: 96, color: c.onPrimary),
              ),
            ),
        ],
      ),
    );
    if (media.length < 2) return photos;
    // Several photos: dots under them say "swipe", the current one long and in the brand colour.
    return Column(
      children: [
        photos,
        const SizedBox(height: 8),
        Row(
          key: Key('post-dots-${widget.post.id}'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < media.length; i++)
              AnimatedContainer(
                duration: VibraMotion.fast,
                curve: VibraMotion.enter,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(color: i == _page ? c.primary : c.line, borderRadius: BorderRadius.circular(3)),
              ),
          ],
        ),
      ],
    );
  }
}

/// The post's text; a #hashtag opens its posts (E-05).
class _PostText extends StatefulWidget {
  const _PostText({required this.text});
  final String text;

  @override
  State<_PostText> createState() => _PostTextState();
}

class _PostTextState extends State<_PostText> with UiStateMixin {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    return Text.rich(
      TextSpan(
        children: hashtagSpans(
          widget.text,
          VibraType.bodyStrong.copyWith(color: c.primary),
          onTag: (tag) {
            final r = TapGestureRecognizer()..onTap = () => context.push(hashtagRoute(tag));
            _recognizers.add(r);
            return r;
          },
        ),
      ),
      style: VibraType.body.copyWith(color: c.ink, height: 1.45),
    );
  }
}

/// .post .acts: like (red when liked) with its count, comments (opens S10), and save.
class _Actions extends ConsumerWidget {
  const _Actions({required this.post, required this.openable});
  final Post post;
  final bool openable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final p = post;
    Widget button({
      required Key key,
      required Widget icon,
      String? label,
      Color? fg,
      Color? bg,
      VoidCallback? onTap,
      required String semantics,
    }) => Semantics(
      button: true,
      label: semantics,
      child: Material(
        color: bg ?? c.cardAlt,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                if (label != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: VibraType.bodySmall.copyWith(color: fg ?? c.chipText, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    Future<void> guard(Future<void> Function() f) async {
      try {
        await f();
      } on ApiException catch (_) {
        if (context.mounted) VibraToast.show(context, context.t('posts.actionError'));
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          button(
            key: Key('post-like-${p.id}'),
            semantics: context.t(p.liked ? 'posts.unlike' : 'posts.like'),
            icon: LikeHeart(key: Key('post-like-heart-${p.id}'), liked: p.liked, color: c.chipText, likedColor: c.danger),
            label: compactCount(p.likeCount),
            fg: p.liked ? c.danger : null,
            bg: p.liked ? context.tones.likedBg : null,
            onTap: () {
              // A like pops; taking it back is a quiet tick.
              p.liked ? Feel.tick() : Feel.pop();
              guard(() => ref.read(postOverridesProvider.notifier).like(p));
            },
          ),
          const SizedBox(width: 6),
          button(
            key: Key('post-comments-${p.id}'),
            semantics: context.t('posts.comments'),
            icon: VIcon(VIcons.comment, size: 18, color: c.chipText),
            label: compactCount(p.commentCount),
            onTap: openable ? () => context.push(postRoute(p.id)) : null,
          ),
          const Spacer(),
          button(
            key: Key('post-save-${p.id}'),
            semantics: context.t(p.saved ? 'posts.unsave' : 'posts.save'),
            icon: VIcon(VIcons.save, size: 18, color: p.saved ? c.primary : c.chipText),
            bg: p.saved ? c.lav2 : null,
            onTap: () => _save(context, ref, p),
          ),
        ],
      ),
    );
  }
}
