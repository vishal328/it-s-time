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
import 'profile_layout.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/fold_text.dart';
import 'profile_posts_list.dart';
import '../../../core/ui/pressable.dart';
import '../../explore/data/posts_controller.dart';
import '../../../core/ui/entrance.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';
import '../../safety/safety.dart';
import '../../../core/ui/verified_badge.dart';
import '../../../core/env.dart';

/// The public share link for a username.
String profileLink(String handle) => '$kSiteUrl/u/$handle';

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

class UserProfileScreen extends ConsumerWidget {
  const UserProfileScreen({super.key, this.userId, this.handle, this.via});
  final String? userId;
  final String? handle;

  /// Where it was opened from (?via=follows, visitors, ...).
  final String? via;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(userProfileProvider((id: userId, handle: handle, via: via)));
    // The loader crossfades into the profile instead of the page popping in.
    return FadeSwitch(
      state: async.value != null ? 'data' : (async.hasError ? 'error' : 'loading'),
      alignment: Alignment.center,
      child: _content(context, ref, async),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, AsyncValue<UserProfile> async) {
    final c = context.colors;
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
    // The brand gradient, as on your own profile: mixing in the avatar's colour turned it muddy (purple
    // and a yellow or green avatar make brown-grey).
    const heroGradient = AppColors.gradient;
    final avatar = AvatarConfig.fromJson(p.avatar.toJson());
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
    // The @handle is in the band; this line is where they are.
    final place = [if (p.city != null && p.city!.isNotEmpty) p.city!, if (p.country != null) p.country!.name].join(', ');

    final chatOn = ref.watch(configProvider).value?.config.features['chat'] ?? true;
    final common = p.commonTagIds.length;
    final key = (id: userId, handle: handle, via: via);
    final name = '${p.displayName ?? ''}${p.age != null ? ', ${p.age}' : ''}';

    return Scaffold(
      backgroundColor: c.bg,
      body: ProfileScaffold(
        key: const Key('user-hero'),
        gradient: heroGradient,
        // Posts first when there are any; otherwise their tags are the more useful page.
        initialTab: p.counters.posts > 0 ? 0 : 1,
        onRefresh: () async {
          ref.invalidate(userProfileProvider(key));
          await Future.wait([
            ref.read(userProfileProvider(key).future),
            ref.read(postListProvider(UserPostsSource(p.id)).notifier).refresh(),
          ]);
        },
        leading: ProfileBarButton(icon: VIcons.back, label: context.t('common.back'), onTap: () => _back(context)),
        actions: [
          ProfileBarButton(
            key: const Key('user-more'),
            icon: VIcons.more,
            label: context.t('userProfile.more'),
            onTap: () => _more(context, ref, p),
          ),
        ],
        title: Text('@${p.handle ?? ''}', key: const Key('profile-handle')),
        band: ProfileBand(
          avatar: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.card,
              border: Border.all(color: c.onPrimary, width: 3),
            ),
            child: VibraAvatar(avatar, size: ProfileBand.avatarSize, online: online),
          ),
          stats: [
            ProfileStat(
              key: const Key('user-stat-2'),
              value: p.counters.posts,
              label: context.t('userProfile.posts'),
              onTap: p.isMe ? null : () => context.push(userPostsRoute(p.id)),
            ),
            ProfileStat(
              key: const Key('user-stat-0'),
              value: followers,
              label: context.t('profile.followers'),
              onTap: () => context.push(followsRoute(p.id, FollowListKind.followers)),
            ),
            ProfileStat(
              key: const Key('user-stat-1'),
              value: p.counters.following,
              label: context.t('profile.following'),
              onTap: () => context.push(followsRoute(p.id, FollowListKind.following)),
            ),
          ],
        ),
        info: (context, selectTab) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      [if (p.country != null) p.country!.flag, name].join(' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VibraType.titleSmall.copyWith(color: c.ink),
                    ),
                  ),
                  if (p.verified) ...[const SizedBox(width: 6), const VerifiedBadge(size: 18)],
                  if (gender != null) ...[const SizedBox(width: 6), GenderSign(gender)],
                ],
              ),
              if (place.isNotEmpty || online)
                Row(
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: place),
                            if (online) ...[
                              if (place.isNotEmpty) const TextSpan(text: ' · '),
                              TextSpan(
                                text: context.t('userProfile.online'),
                                style: VibraType.bodySmall.copyWith(color: AppColors.onlineText, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ],
                        ),
                        key: const Key('user-place'),
                        style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              if (identity.isNotEmpty || orientation.isNotEmpty)
                Text(
                  [if (identity.isNotEmpty) identity, if (orientation.isNotEmpty) orientation].join(' · '),
                  key: const Key('user-identity'),
                  style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w700),
                ),
              if (p.bio != null) ...[
                const SizedBox(height: 8),
                FoldText(
                  p.bio!,
                  key: const Key('user-bio'),
                  style: VibraType.body.copyWith(color: c.ink),
                ),
              ],
              if (p.vibe != null || common > 0) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (p.vibe != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: c.vibePillBg, borderRadius: BorderRadius.circular(20)),
                        child: VibeLabel(
                          vibeKey: p.vibe!.key,
                          emoji: p.vibe!.emoji,
                          label: p.vibe!.label,
                          iconColor: c.vibePillText,
                          style: VibraType.bodySmall.copyWith(color: c.vibePillText, fontWeight: FontWeight.w800),
                        ),
                      ),
                    if (common > 0)
                      Pressable(
                        child: GestureDetector(
                          key: const Key('user-common'),
                          onTap: () => selectTab(1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: AppColors.commonCardBg, borderRadius: BorderRadius.circular(20)),
                            child: IconText(
                              VIcons.target,
                              context.t(common == 1 ? 'userProfile.commonOne' : 'userProfile.commonMany', {'n': '$common'}),
                              style: VibraType.bodySmall.copyWith(color: AppColors.commonCardText, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (!p.isMe) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (chatOn) ...[Expanded(child: _ChatButton(userId: p.id)), const SizedBox(width: 10)],
                    Expanded(
                      child: VibraButton(
                        key: const Key('user-follow'),
                        small: true,
                        // They follow you already: the nudge to follow back.
                        label: context.t(
                          following
                              ? 'follows.following'
                              : p.followsYou
                              ? 'follows.followBack'
                              : 'follows.followPlus',
                        ),
                        variant: following ? VibraButtonVariant.white : VibraButtonVariant.ghost,
                        onPressed: () => toggleFollow(context, ref, userId: p.id, name: p.displayName ?? '', was: following),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        tabs: [
          ProfileTab(
            key: const Key('user-tab-posts'),
            icon: VIcons.image,
            label: context.t('userProfile.posts'),
            slivers: (_) => [ProfilePostsList(userId: p.id, isMe: p.isMe)],
          ),
          ProfileTab(
            key: const Key('user-tab-tags'),
            icon: VIcons.tag,
            label: context.t('profile.tags'),
            slivers: (context) => [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    key: const Key('user-tags'),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // What you share comes first: the conversation starters, before all their tags.
                        if (common > 0 && catalog != null) ...[
                          IconText(
                            VIcons.target,
                            context.t(common == 1 ? 'userProfile.commonOne' : 'userProfile.commonMany', {'n': '$common'}),
                            style: VibraType.bodyStrong.copyWith(color: AppColors.commonCardText, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            key: const Key('user-tags-common'),
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final t in catalog.categories.expand((x) => x.tags))
                                if (p.commonTagIds.contains(t.id)) VibraTag(label: t.label, common: true),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Divider(height: 1, thickness: 1, color: c.rowDivider),
                          ),
                        ],
                        if (catalog != null) TagsSection(catalog: catalog, tagIds: p.tagIds, common: p.commonTagIds.toSet()),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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
    small: true,
    icon: const VIcon(VIcons.chat, size: 17),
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
