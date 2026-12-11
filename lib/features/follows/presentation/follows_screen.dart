// S17 · Followers / Following (prototype `follows`): sub header with the tab name, the segment, and a
// card of rows (avatar, name and flag, one line of bio, Follow / Follow back / Following). Paged: the
// next page loads when the list nears its end. Empty: the followers-none illustration.
// Avatars show the online dot from presence (D-01) while the row is on screen.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/vibra_scroll_list.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/follows_controller.dart';
import '../../../core/ui/entrance.dart';
import '../../../core/ui/pressable.dart';
import '../../../core/sound/vibra_sound.dart';

/// The S17 route for [userId]'s list.
String followsRoute(String userId, FollowListKind kind) => '/users/$userId/${kind.name}';

class FollowsScreen extends ConsumerWidget {
  const FollowsScreen({super.key, required this.userId, required this.kind});
  final String userId;
  final FollowListKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final key = (userId: userId, kind: kind);
    final async = ref.watch(followListProvider(key));
    final title = context.t(kind == FollowListKind.followers ? 'profile.followers' : 'profile.following');

    Widget body;
    final s = async.value;
    if (s == null) {
      body = Center(
        child: async.hasError
            ? Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.t(
                        async.error is ApiException && (async.error! as ApiException).status == 404
                            ? 'userProfile.notFound'
                            : 'follows.loadError',
                      ),
                      style: VibraType.body.copyWith(color: c.muted),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    VibraButton(
                      label: context.t('common.retry'),
                      variant: VibraButtonVariant.ghost,
                      expand: false,
                      onPressed: () => ref.invalidate(followListProvider(key)),
                    ),
                  ],
                ),
              )
            : const VibraLoader(),
      );
    } else if (s.items.isEmpty) {
      body = RefreshIndicator(
        onRefresh: () => ref.refresh(followListProvider(key).future),
        child: const VibraScrollList(bottom: 30, empty: EmptyState('followers-none')),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () => ref.refresh(followListProvider(key).future),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 600) ref.read(followListProvider(key).notifier).loadMore();
            return false;
          },
          child: EntranceGroup(
            child: ListView(
              key: const Key('follows-list'),
              padding: const EdgeInsets.only(bottom: 30),
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
                  ),
                  child: Column(
                    children: [
                      for (final (i, item) in s.items.indexed)
                        Entrance(
                          index: i,
                          child: Column(
                            children: [
                              if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                              _FollowRow(item: item, kind: kind),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (s.loadingMore)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: VibraLoader()),
                  ),
                if (s.moreError)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: VibraButton(
                        label: context.t('common.retry'),
                        variant: VibraButtonVariant.ghost,
                        expand: false,
                        onPressed: () => ref.read(followListProvider(key).notifier).loadMore(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VibraSubHeader(title: title, onBack: () => context.canPop() ? context.pop() : context.go('/')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: VibraSegment<FollowListKind>(
                options: [
                  (FollowListKind.followers, context.t('profile.followers')),
                  (FollowListKind.following, context.t('profile.following')),
                ],
                selected: kind,
                onChanged: (k) {
                  if (k != kind) context.replace(followsRoute(userId, k));
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FadeSwitch(
                state: s == null ? (async.hasError ? 'error' : 'loading') : (s.items.isEmpty ? 'empty' : 'list'),
                alignment: Alignment.center,
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowRow extends ConsumerWidget {
  const _FollowRow({required this.item, required this.kind});
  final FollowListItem item;
  final FollowListKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    void open() => context.push(item.isMe ? '/profile' : '/users/${item.id}?via=follows');
    return Pressable.row(
      child: InkWell(
        key: Key('follow-row-${item.id}'),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              VibraAvatar(
                AvatarConfig.fromJson(item.avatar.toJson()),
                size: 48,
                online: !item.isMe && ref.watch(isOnlineProvider(item.id)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: item.displayName ?? '',
                            style: VibraType.bodyStrong.copyWith(color: c.ink, fontWeight: FontWeight.w800),
                          ),
                          if (item.flag != null) TextSpan(text: ' ${item.flag}', style: VibraType.bodySmall),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.bio != null && item.bio!.isNotEmpty)
                      Text(
                        item.bio!.replaceAll('\n', ' '),
                        style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (!item.isMe) ...[
                const SizedBox(width: 13),
                FollowPill(userId: item.id, name: item.displayName ?? '', loaded: item.isFollowing, followsYou: item.followsYou),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// .follow-btn: "Follow", "Follow back" (they follow you) or "Following" (tap to unfollow).
class FollowPill extends ConsumerWidget {
  const FollowPill({super.key, required this.userId, required this.name, required this.loaded, this.followsYou = false});
  final String userId;
  final String name;

  /// Whether you followed them when the list loaded.
  final bool loaded;
  final bool followsYou;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final on = isFollowingNow(ref.watch(followOverridesProvider), userId, loaded);
    final label = on ? 'follows.following' : (followsYou ? 'follows.followBack' : 'follows.follow');
    return Semantics(
      button: true,
      child: GestureDetector(
        key: Key('follow-$userId'),
        onTap: () => toggleFollow(context, ref, userId: userId, name: name, was: on),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: on ? c.followOnBg : c.lav2, borderRadius: BorderRadius.circular(10)),
          child: Text(
            context.t(label),
            style: VibraType.bodySmall.copyWith(color: on ? c.muted : c.primary, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

/// Follows or unfollows with the prototype's toasts ("Following Omar" / "Unfollowed").
Future<void> toggleFollow(BuildContext context, WidgetRef ref, {required String userId, required String name, required bool was}) async {
  was ? Feel.tick() : Feel.pop();
  final toast = was ? context.t('follows.unfollowed') : context.t('follows.nowFollowing', {'name': name});
  final error = context.t('follows.error');
  try {
    final s = await ref.read(followOverridesProvider.notifier).setFollowing(userId, follow: !was, was: was);
    if (s != null && context.mounted) VibraToast.show(context, toast);
  } on ApiException catch (_) {
    if (context.mounted) VibraToast.show(context, error);
  }
}
