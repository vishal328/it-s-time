// S10 · Post (prototype `post`): the sub-header, the post, and "Comments · N" with each comment in a
// soft bubble (its replies under it, one level), then the "Add a comment…" composer. Reply answers a
// comment; Delete is offered on your comments and on any comment under your post.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/time_ago.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/vibra_scroll_list.dart';
import '../../../core/ui/vibra_card.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/posts_controller.dart';
import 'post_card.dart';
import '../../home/live_sync.dart';
import '../../home/refresh_on_open.dart';
import '../../profile/data/me_controller.dart';
import '../../../core/ui/ui_state.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({super.key, required this.postId});
  final String postId;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> with UiStateMixin {
  final _text = TextEditingController();
  ({String id, String name})? _replyTo;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(Post post) async {
    final t = _text.text.trim();
    if (t.isEmpty || _sending) return;
    ui.update(() => _sending = true);
    try {
      await ref.read(commentsProvider(widget.postId).notifier).add(t, parentId: _replyTo?.id, post: post);
      _text.clear();
      ui.update(() => _replyTo = null);
    } on ApiException catch (e) {
      if (mounted) {
        VibraToast.show(context, context.t(e.code == 'BLOCKED_WORDS' ? 'comments.blockedWords' : 'comments.sendError'));
      }
    } finally {
      if (mounted) ui.update(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final async = ref.watch(postProvider(widget.postId));
    final loaded = async.value;
    final post = loaded == null ? null : (ref.watch(postOverridesProvider)[loaded.id] ?? loaded);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VibraSubHeader(title: context.t('post.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: switch (async) {
                AsyncData() when post != null => NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.extentAfter < 400) ref.read(commentsProvider(widget.postId).notifier).loadMore();
                    return false;
                  },
                  child: ListView(
                    key: const Key('post-detail-list'),
                    padding: const EdgeInsets.only(bottom: 20),
                    children: [
                      PostCard(post: post, openable: false, onDeleted: () => Navigator.of(context).maybePop()),
                      _Comments(post: post, onReply: (id, name) => ui.update(() => _replyTo = (id: id, name: name))),
                    ],
                  ),
                ),
                AsyncError() => Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    context.t('post.gone'),
                    key: const Key('post-gone'),
                    textAlign: TextAlign.center,
                    style: VibraType.body.copyWith(color: c.muted),
                  ),
                ),
                _ => const Center(child: VibraLoader()),
              },
            ),
            if (post != null) ...[
              if (_replyTo != null)
                Container(
                  key: const Key('replying-to'),
                  color: c.card,
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.t('comments.replyingTo', {'name': _replyTo!.name}),
                          style: VibraType.bodySmall.copyWith(color: c.muted),
                        ),
                      ),
                      IconButton(
                        tooltip: context.t('common.close'),
                        onPressed: () => ui.update(() => _replyTo = null),
                        icon: VIcon(VIcons.close, size: 16, color: c.muted),
                      ),
                    ],
                  ),
                ),
              // .composer
              Container(
                padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + MediaQuery.paddingOf(context).bottom),
                decoration: BoxDecoration(
                  color: c.card,
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(15)),
                        alignment: Alignment.centerLeft,
                        child: TextField(
                          key: const Key('comment-input'),
                          controller: _text,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(post),
                          style: VibraType.body.copyWith(color: c.ink),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: context.t('comments.add'),
                            hintStyle: VibraType.body.copyWith(color: c.subtle),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      label: context.t('comments.send'),
                      child: GestureDetector(
                        key: const Key('comment-send'),
                        onTap: () => _send(post),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(14)),
                          alignment: Alignment.center,
                          child: _sending ? const VibraDots() : VIcon(VIcons.send, size: 20, color: c.onPrimary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The comments card: "Comments · N", each comment and its replies, or "Be the first to comment."
class _Comments extends ConsumerWidget {
  const _Comments({required this.post, required this.onReply});
  final Post post;
  final void Function(String commentId, String name) onReply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(commentsProvider(post.id));
    final s = async.value;
    // Your own comments show your avatar as it is now (a comment keeps the one you had then).
    final me = ref.watch(meProvider.select((m) => m.value?.me));
    Map<String, Object?> avatarOf(String authorId, Map<String, Object?> saved) =>
        me != null && authorId == me.id ? me.avatar.toJson() : saved;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: VibraCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              // The post's count, unless the whole list came back empty (comments since removed or
              // hidden from you): then the header agrees with "Be the first to comment."
              context.t('comments.title', {'n': '${s != null && s.items.isEmpty && s.nextCursor == null ? 0 : post.commentCount}'}),
              key: const Key('comments-title'),
              style: VibraType.bodyStrong.copyWith(color: c.ink),
            ),
            if (s == null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: async.hasError
                      ? Text(context.t('comments.loadError'), style: VibraType.bodySmall.copyWith(color: c.muted))
                      : const VibraLoader(),
                ),
              )
            else if (s.items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(context.t('comments.none'), style: VibraType.body.copyWith(color: c.muted)),
              )
            else ...[
              for (final cm in s.items) ...[
                _CommentRow(
                  post: post,
                  id: cm.id,
                  author: (name: cm.author.displayName ?? '', avatar: avatarOf(cm.author.id, cm.author.avatar.toJson())),
                  text: cm.text,
                  createdAt: cm.createdAt,
                  canDelete: cm.canDelete,
                  replies: cm.replyCount,
                  onReply: () => onReply(cm.id, cm.author.displayName ?? ''),
                ),
                for (final r in s.moreReplies[cm.id] ?? cm.replies)
                  Padding(
                    padding: const EdgeInsets.only(left: 44),
                    child: _CommentRow(
                      post: post,
                      id: r.id,
                      author: (name: r.author.displayName ?? '', avatar: avatarOf(r.author.id, r.author.avatar.toJson())),
                      text: r.text,
                      createdAt: r.createdAt,
                      canDelete: r.canDelete,
                      replies: 0,
                      small: true,
                      onReply: () => onReply(cm.id, r.author.displayName ?? ''),
                    ),
                  ),
                if (s.moreReplies[cm.id] == null && cm.replyCount > cm.replies.length)
                  Padding(
                    padding: const EdgeInsets.only(left: 44, top: 6),
                    child: GestureDetector(
                      key: Key('more-replies-${cm.id}'),
                      onTap: () => ref.read(commentsProvider(post.id).notifier).loadReplies(cm.id),
                      child: Text(
                        context.t('comments.moreReplies', {'n': '${cm.replyCount - cm.replies.length}'}),
                        style: VibraType.bodySmall.copyWith(color: c.primary, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
              if (s.loadingMore)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: VibraLoader()),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CommentRow extends ConsumerWidget {
  const _CommentRow({
    required this.post,
    required this.id,
    required this.author,
    required this.text,
    required this.createdAt,
    required this.canDelete,
    required this.replies,
    required this.onReply,
    this.small = false,
  });
  final Post post;
  final String id;
  final ({String name, Map<String, Object?> avatar}) author;
  final String text;
  final DateTime createdAt;
  final bool canDelete;
  final int replies;
  final VoidCallback onReply;
  final bool small;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showVibraSheet<bool>(
      context,
      builder: (sheet) => VibraSheetOption(
        key: const Key('comment-delete-confirm'),
        label: context.t('comments.delete'),
        danger: true,
        onTap: () => Navigator.of(sheet).pop(true),
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(commentsProvider(post.id).notifier).delete(id, post: post, replies: replies);
    } on ApiException catch (_) {
      if (context.mounted) VibraToast.show(context, context.t('comments.deleteError'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Padding(
      key: Key('comment-$id'),
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VibraAvatar(AvatarConfig.fromJson(author.avatar), size: small ? 28 : 34),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onLongPress: canDelete ? () => _delete(context, ref) : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(14)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          author.name,
                          style: VibraType.bodySmall.copyWith(color: c.ink, fontWeight: FontWeight.w800),
                        ),
                        Text(text, style: VibraType.note.copyWith(color: c.ink)),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 4),
                  child: Wrap(
                    spacing: 12,
                    children: [
                      Text(timeAgo(L10nScope.of(context), createdAt, DateTime.now()), style: VibraType.caption.copyWith(color: c.muted)),
                      GestureDetector(
                        key: Key('reply-$id'),
                        onTap: onReply,
                        child: Text(
                          context.t('comments.reply'),
                          style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (canDelete) ...[
                        GestureDetector(
                          key: Key('delete-$id'),
                          onTap: () => _delete(context, ref),
                          child: Text(
                            context.t('comments.deleteShort'),
                            style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// E-05: a list of posts with its own header: #hashtag, or Saved.
class PostListScreen extends ConsumerWidget {
  const PostListScreen({super.key, required this.source, required this.title, required this.emptyText});
  final PostSource source;
  final String title;

  /// The empty state's words (the feed picture).
  final String emptyText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(postListProvider(source));
    final s = async.value;
    // Opened again later: the hashtag's or Saved's posts refresh behind what is shown.
    return RefreshOnOpen(
      onOpen: (ref) => ref.read(liveSyncProvider).posts(source),
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: Column(
            children: [
              VibraSubHeader(title: title, onBack: () => Navigator.of(context).pop()),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => ref.read(postListProvider(source).notifier).refresh(),
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n.metrics.extentAfter < 800) ref.read(postListProvider(source).notifier).loadMore();
                      return false;
                    },
                    child: VibraScrollList(
                      key: const Key('post-list'),
                      bottom: 30,
                      empty: s != null && s.items.isEmpty ? EmptyState('feed-none', textId: emptyText, key: const Key('list-empty')) : null,
                      children: [
                        if (s == null)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: async.hasError
                                  ? Text(context.t('explore.loadError'), style: VibraType.body.copyWith(color: c.muted))
                                  : const VibraLoader(),
                            ),
                          )
                        else ...[
                          for (final p in s.items) PostCard(key: ValueKey('list-${p.id}'), post: p),
                          if (s.loadingMore)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: VibraLoader()),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
