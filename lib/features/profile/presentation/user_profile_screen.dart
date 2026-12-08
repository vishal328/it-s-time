// S07 · Another person's profile (prototype `profile`): the hero in their avatar colour, name, flag,
// age and gender sign, identity and orientation (only when they show them), @handle · city, country,
// bio, vibe, Follow (E-01), stat cards (Followers and Following open S17), "N tags in common" and their
// tags with yours highlighted. ⋯ → Share profile. Online: the green dot and "· Online" (D-01 presence).
// Chat, Gift, Report and Block appear with their tickets (C-01, G-02, S-01).
import '../../../core/ui/vibe_icon.dart';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/gender_sign.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../../chats/presentation/conversation_screen.dart';
import '../../follows/data/follows_controller.dart';
import '../../follows/presentation/follows_screen.dart';
import '../../tags/data/tag_catalog_repository.dart';
import 'tags_section.dart';
import 'my_posts_carousel.dart';
import '../../explore/data/posts_controller.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/status_bar_scrim.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';
import '../../safety/safety.dart';
import '../../../core/ui/verified_badge.dart';

/// The public share link for a username.
String profileLink(String handle) => 'https://vibra.app/u/$handle';

/// A profile by user ID or by username (share links).
/// Opening it records a visit (E-07); [via] says where it was opened from (null for share links:
/// the server records "link").
final userProfileProvider = FutureProvider.autoDispose.family<UserProfile, ({String? id, String? handle, String? via})>(
  retry: retryOnlyTransient,
  (ref, key) async {
    final api = ref.watch(apiProvider).profile;
    final via = GetUserVia.values.where((v) => v.value == key.via).firstOrNull;
    try {
      final res = key.id != null ? await api.getUser(id: key.id!, via: via) : await api.getUserByHandle(handle: key.handle!);
      return res.data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  },
);

Color _hex(String hex) => Color(int.parse('FF${hex.substring(1)}', radix: 16));

class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key, this.userId, this.handle, this.via});
  final String? userId;
  final String? handle;

  /// Where it was opened from (?via=follows, visitors, ...).
  final String? via;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(userProfileProvider((id: userId, handle: handle, via: via)));
    final p = async.value;
    if (p == null) {
      final notFound = async.error is ApiException && (async.error! as ApiException).status == 404;
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(
          backgroundColor: c.bg,
          surfaceTintColor: c.bg,
          leading: IconButton(icon: const VIcon(VIcons.back), onPressed: () => _back(context)),
        ),
        body: Center(
          child: async.hasError
              ? notFound
                    ? Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.t('userProfile.notFound'),
                              style: VibraType.titleSmall.copyWith(color: c.ink),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              context.t('userProfile.notFoundBody'),
                              style: VibraType.body.copyWith(color: c.muted),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : VibraButton(
                        label: context.t('common.retry'),
                        variant: VibraButtonVariant.ghost,
                        expand: false,
                        onPressed: () => ref.invalidate(userProfileProvider((id: userId, handle: handle, via: via))),
                      )
              : const VibraLoader(),
        ),
      );
    }
    final catalog = ref.watch(tagCatalogProvider).value;
    final avatar = AvatarConfig.fromJson(p.avatar.toJson());
    final base = _hex(avatar.color);
    final top = MediaQuery.paddingOf(context).top;
    // The brand gradient tinted with the person's avatar colour: personal, but never a dull grey or
    // brown band.
    final heroGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [for (final g in AppColors.gradient.colors) Color.lerp(g, base, .3)!],
    );
    final shown = p.tagIds.toSet();
    final overrides = ref.watch(followOverridesProvider);
    final following = isFollowingNow(overrides, p.id, p.isFollowing);
    final followers = followersNow(overrides, p.id, loaded: p.counters.followers, loadedFollowing: p.isFollowing);
    final online = !p.isMe && ref.watch(isOnlineProvider(p.id));

    // Identity and orientation lines and the gender sign, only from categories the person shows.
    String labelsOf(String cat) =>
        catalog?.categories
            .where((x) => x.key == cat)
            .expand((x) => x.tags)
            .where((t) => shown.contains(t.id))
            .map((t) => t.label)
            .join(', ') ??
        '';
    final identity = labelsOf('identity');
    final orientation = labelsOf('sexuality');
    final identityKeys =
        catalog?.categories
            .where((x) => x.key == 'identity')
            .expand((x) => x.tags)
            .where((t) => shown.contains(t.id))
            .map((t) => t.key)
            .toSet() ??
        {};
    final gender = identityKeys.contains('woman') || identityKeys.contains('trans-woman')
        ? 'f'
        : identityKeys.contains('man') || identityKeys.contains('trans-man')
        ? 'm'
        : identityKeys.contains('non-binary') || identityKeys.contains('genderqueer') || identityKeys.contains('agender')
        ? 'n'
        : null;
    final place = [
      '@${p.handle ?? ''}',
      [if (p.city != null && p.city!.isNotEmpty) p.city!, if (p.country != null) p.country!.name].join(', '),
    ].where((x) => x.isNotEmpty).join(' · ');

    return Scaffold(
      backgroundColor: c.bg,
      body: StatusBarScrim(
        showAfter: 116,
        // The hero's gradient down to its rounded corners (70 - 34 below the 42 px buttons).
        header: (decoration: BoxDecoration(gradient: heroGradient), height: top + 82),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              key: const Key('user-hero'),
              padding: EdgeInsets.fromLTRB(16, top + 4, 16, 70),
              decoration: BoxDecoration(
                gradient: heroGradient,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
              ),
              child: Row(
                children: [
                  _HeroButton(icon: VIcons.back, label: context.t('common.back'), onTap: () => _back(context)),
                  const Spacer(),
                  _HeroButton(
                    key: const Key('user-more'),
                    icon: VIcons.more,
                    label: context.t('userProfile.more'),
                    onTap: () => _more(context, ref, p),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -62),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.card,
                        border: Border.all(color: c.bg, width: 5),
                      ),
                      child: VibraAvatar(avatar, size: 116, online: online),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            [
                              if (p.country != null) p.country!.flag,
                              '${p.displayName ?? ''}${p.age != null ? ', ${p.age}' : ''}',
                            ].join(' '),
                            style: VibraType.titleMedium.copyWith(color: c.ink),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        if (p.verified) ...[const SizedBox(width: 8), const VerifiedBadge(size: 20)],
                        if (gender != null) ...[const SizedBox(width: 8), GenderSign(gender)],
                      ],
                    ),
                    if (identity.isNotEmpty || orientation.isNotEmpty)
                      Text(
                        [if (identity.isNotEmpty) identity, if (orientation.isNotEmpty) orientation].join(' · '),
                        key: const Key('user-identity'),
                        style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w700),
                      ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: place),
                          if (online) ...[
                            const TextSpan(text: ' · '),
                            TextSpan(
                              text: context.t('userProfile.online'),
                              style: VibraType.bodySmall.copyWith(color: AppColors.onlineText, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      ),
                      key: const Key('user-place'),
                      style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                    if (p.bio != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        p.bio!,
                        style: VibraType.bodyLarge.copyWith(color: c.ink),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (p.vibe != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(color: c.vibePillBg, borderRadius: BorderRadius.circular(8)),
                        child: VibeLabel(
                          vibeKey: p.vibe!.key,
                          emoji: p.vibe!.emoji,
                          label: p.vibe!.label,
                          iconColor: c.vibePillText,
                          style: VibraType.bodySmall.copyWith(color: c.vibePillText, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                    if (!p.isMe) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          if (ref.watch(configProvider).value?.config.features['chat'] ?? true) ...[
                            Expanded(child: _ChatButton(userId: p.id)),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: VibraButton(
                              key: const Key('user-follow'),
                              label: context.t(following ? 'follows.following' : 'follows.followPlus'),
                              variant: following ? VibraButtonVariant.white : VibraButtonVariant.ghost,
                              onPressed: () => toggleFollow(context, ref, userId: p.id, name: p.displayName ?? '', was: following),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        for (final (i, (n, key, kind)) in [
                          (followers, 'profile.followers', FollowListKind.followers),
                          (p.counters.following, 'profile.following', FollowListKind.following),
                          (p.counters.posts, 'userProfile.posts', null),
                        ].indexed) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(
                            child: _Stat(
                              key: Key('user-stat-$i'),
                              value: n,
                              label: context.t(key),
                              onTap: kind != null
                                  ? () => context.push(followsRoute(p.id, kind))
                                  : p.isMe
                                  ? null
                                  : () => context.push(userPostsRoute(p.id)),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (p.commonTagIds.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        key: const Key('user-common'),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(color: AppColors.commonCardBg, borderRadius: BorderRadius.circular(22)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconText(
                              VIcons.target,
                              context.t(p.commonTagIds.length == 1 ? 'userProfile.commonOne' : 'userProfile.commonMany', {
                                'n': '${p.commonTagIds.length}',
                              }),
                              style: VibraType.bodyStrong.copyWith(color: AppColors.commonCardText, fontWeight: FontWeight.w800),
                            ),
                            Text(context.t('userProfile.commonBody'), style: VibraType.bodySmall.copyWith(color: c.muted)),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: c.card,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.t('profile.tags'), style: VibraType.headline.copyWith(color: c.ink)),
                          const SizedBox(height: 12),
                          if (catalog != null) TagsSection(catalog: catalog, tagIds: p.tagIds, common: p.commonTagIds.toSet()),
                        ],
                      ),
                    ),
                    if (!p.isMe) _UserPosts(userId: p.id),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _back(BuildContext context) => context.canPop() ? context.pop() : context.go('/');

  Future<void> _more(BuildContext context, WidgetRef ref, UserProfile p) => showVibraSheet<void>(
    context,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VibraSheetOption(
          key: const Key('user-share'),
          label: sheet.t('userProfile.share'),
          onTap: () async {
            Navigator.of(sheet).pop();
            await Clipboard.setData(ClipboardData(text: profileLink(p.handle ?? '')));
            if (context.mounted) VibraToast.show(context, context.t('userProfile.linkCopied'));
          },
        ),
        if (!p.isMe) ...[
          VibraSheetOption(
            key: const Key('user-report'),
            label: sheet.t('report.action'),
            onTap: () {
              Navigator.of(sheet).pop();
              showReportSheet(
                context,
                ref,
                title: context.t('report.title', {'name': p.displayName ?? ''}),
                targetType: ReportBodyTargetType.user,
                targetId: p.id,
              );
            },
          ),
          VibraSheetOption(
            key: const Key('user-block'),
            label: sheet.t('block.action'),
            danger: true,
            onTap: () async {
              Navigator.of(sheet).pop();
              if (await blockUser(context, ref, userId: p.id, name: p.displayName ?? '') && context.mounted) {
                Navigator.of(context).maybePop();
              }
            },
          ),
        ],
        const SizedBox(height: 14),
        VibraButton(label: sheet.t('userProfile.cancel'), variant: VibraButtonVariant.white, onPressed: () => Navigator.of(sheet).pop()),
      ],
    ),
  );
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({super.key, required this.icon, required this.label, required this.onTap});
  final VIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(color: AppColors.heroButton, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: VIcon(icon, size: 22, color: context.colors.onPrimary),
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.value, required this.label, this.onTap});
  final int value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final card = Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Text('$value', style: VibraType.stat.copyWith(color: c.ink)),
          Text(
            label,
            style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    return onTap == null
        ? card
        : Semantics(
            button: true,
            child: GestureDetector(onTap: onTap, child: card),
          );
  }
}

/// "Chat" (.btn.grad with the chat icon): starts or opens the chat (C-04).
class _ChatButton extends ConsumerStatefulWidget {
  const _ChatButton({required this.userId});
  final String userId;

  @override
  ConsumerState<_ChatButton> createState() => _ChatButtonState();
}

class _ChatButtonState extends ConsumerState<_ChatButton> with UiStateMixin {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => VibraButton(
    key: const Key('user-chat'),
    label: context.t('userProfile.chat'),
    variant: VibraButtonVariant.gradient,
    icon: const VIcon(VIcons.chat, size: 19),
    loading: _busy,
    onPressed: _busy
        ? null
        : () async {
            ui.update(() => _busy = true);
            await openChatWith(context, ref, widget.userId);
            if (mounted) ui.update(() => _busy = false);
          },
  );
}

/// S07's posts route: everything [userId] shares with you, as a list.
String userPostsRoute(String userId) => '/users/$userId/posts';

/// Their posts as the same swipe cards as your own profile, or "No posts yet".
class _UserPosts extends ConsumerWidget {
  const _UserPosts({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final source = UserPostsSource(userId);
    final s = ref.watch(postListProvider(source)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
          child: Text(context.t('userProfile.posts').toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
        ),
        if (s == null)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: VibraLoader()),
          )
        else if (s.items.isEmpty)
          const EmptyState('feed-none', key: Key('user-posts-empty'), textId: 'userposts-none')
        else
          MyPostsCarousel(posts: s.items, hasMore: s.hasMore, onLoadMore: () => ref.read(postListProvider(source).notifier).loadMore()),
      ],
    );
  }
}
