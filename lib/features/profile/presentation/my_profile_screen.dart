// S14 · My profile: the gradient band with Settings, the avatar with its Avatar Studio badge and the
// counts beside it, then name, @username · country, bio, the vibe and Edit pills, then the tabs: Posts
// (a grid, E-04, with Saved and "+ New"), Tags and Activity (Achievements, Verification).
import '../../../core/ui/vibe_icon.dart';
import '../../../core/ui/ui_state.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../../follows/data/follows_controller.dart';
import '../../follows/presentation/follows_screen.dart';
import '../../visitors/data/visitors_controller.dart';
import '../../visitors/presentation/visitors_screen.dart';
import '../../tags/data/tag_catalog_repository.dart';
import '../data/me_controller.dart';
import 'tags_section.dart';
import 'vibe_sheet.dart';
import '../../achievements/achievements_screen.dart';
import '../../explore/presentation/explore_screen.dart';
import '../../../core/ui/icon_text.dart';
import 'profile_layout.dart';
import 'user_profile_screen.dart' show profileLink;
import '../../../core/ui/fold_text.dart';
import '../../../core/ui/pressable.dart';
import 'profile_posts_list.dart';
import '../../explore/data/posts_controller.dart';
import '../../settings/settings_screen.dart';
import '../../../core/ui/verified_badge.dart';
import '../../verification/verification_screen.dart';
import '../../../core/providers.dart';

/// Shows a refused edit once (offline edits the server turned down).
void showRefused(BuildContext context, WidgetRef ref, MeView? v) {
  if (v?.refused == null) return;
  final code = v!.refused!;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    VibraToast.show(context, context.t(profileErrorKey(code)));
    ref.read(meProvider.notifier).clearRefused();
  });
}

String profileErrorKey(String code) => switch (code) {
  'USERNAME_TAKEN' => 'profile.error.usernameTaken',
  'USERNAME_TOO_SOON' => 'profile.error.usernameSoon',
  'USERNAME_RESERVED' => 'profile.error.usernameReserved',
  'INVALID_USERNAME' => 'profile.error.usernameFormat',
  'NAME_NOT_ALLOWED' => 'onboarding.error.name',
  'INVALID_NAME' => 'onboarding.error.nameLength',
  'BIO_NOT_ALLOWED' => 'profile.error.bio',
  'BIO_TOO_LONG' => 'profile.error.bioLength',
  'TOO_MANY_TAGS' => 'onboarding.error.maxTags',
  _ => 'profile.error.generic',
};

class MyProfileScreen extends ConsumerWidget {
  const MyProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final view = ref.watch(meProvider);
    showRefused(context, ref, view.value);
    final me = view.value?.me;
    if (me == null) {
      return Scaffold(
        backgroundColor: c.bg,
        body: Center(
          child: view.hasError
              ? VibraButton(
                  label: context.t('common.retry'),
                  variant: VibraButtonVariant.ghost,
                  expand: false,
                  onPressed: () => ref.invalidate(meProvider),
                )
              : const VibraLoader(),
        ),
      );
    }
    final catalog = ref.watch(tagCatalogProvider).value;
    final avatar = AvatarConfig.fromJson(me.avatar.toJson());
    return Scaffold(
      backgroundColor: c.bg,
      body: ProfileScaffold(
        gradient: AppColors.gradient,
        // Clear of the floating tab bar.
        bottomInset: MediaQuery.paddingOf(context).bottom,
        onRefresh: () =>
            Future.wait([ref.read(meProvider.notifier).sync(), ref.read(postListProvider(UserPostsSource(me.id)).notifier).refresh()]),
        actions: [
          // Your profile link, ready to paste anywhere.
          ProfileBarButton(
            key: const Key('my-share'),
            icon: VIcons.share,
            label: context.t('userProfile.share'),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: profileLink(me.handle ?? '')));
              if (context.mounted) VibraToast.show(context, context.t('userProfile.linkCopied'));
            },
          ),
          ProfileBarButton(
            key: const Key('my-saved'),
            icon: VIcons.save,
            label: context.t('profile.saved'),
            onTap: () => context.push(savedRoute),
          ),
          ProfileBarButton(
            key: const Key('profile-settings'),
            icon: VIcons.gear,
            label: context.t('settings.open'),
            onTap: () => context.push(settingsRoute),
          ),
        ],
        title: Text('@${me.handle ?? ''}', key: const Key('profile-handle')),
        band: ProfileBand(
          avatar: Semantics(
            button: true,
            label: context.t('profile.changeAvatar'),
            child: GestureDetector(
              key: const Key('profile-avatar'),
              onTap: () => context.push('/me/avatar'),
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.card,
                      border: Border.all(color: c.onPrimary, width: 3),
                    ),
                    child: VibraAvatar(avatar, size: ProfileBand.avatarSize),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.onPrimary, width: 2.5),
                      ),
                      alignment: Alignment.center,
                      child: VIcon(VIcons.sparkle, size: 13, color: c.onPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          stats: [
            ProfileStat(
              key: const Key('my-stat-0'),
              value: me.counters.followers,
              label: context.t('profile.followers'),
              onTap: () => context.push(followsRoute(me.id, FollowListKind.followers)),
            ),
            ProfileStat(
              key: const Key('my-stat-1'),
              value: me.counters.following,
              label: context.t('profile.following'),
              onTap: () => context.push(followsRoute(me.id, FollowListKind.following)),
            ),
            ProfileStat(
              key: const Key('my-stat-2'),
              value: me.counters.visitors,
              label: context.t('profile.visitors'),
              badge: me.newVisitors,
              badgeLabel: context.t('visitors.newBadge', {'n': '${me.newVisitors}'}),
              onTap: () => context.push(visitorsRoute(VisitsKind.viewedMe)),
            ),
          ],
        ),
        info: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      me.displayName ?? context.t('profile.you'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VibraType.titleSmall.copyWith(color: c.ink),
                    ),
                  ),
                  if (me.verified) ...[const SizedBox(width: 6), const VerifiedBadge(size: 18)],
                ],
              ),
              if (me.country != null)
                Text(
                  '${me.country!.flag} ${me.country!.name}',
                  key: const Key('my-place'),
                  style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 8),
              if (me.bio != null && me.bio!.trim().isNotEmpty)
                FoldText(
                  me.bio!,
                  key: const Key('my-bio'),
                  style: VibraType.body.copyWith(color: c.ink),
                )
              else
                // No bio yet: a quiet invitation where the bio would be.
                GestureDetector(
                  key: const Key('profile-add-bio'),
                  onTap: () => context.push('/profile/edit'),
                  child: Text(
                    context.t('profile.addBio'),
                    style: VibraType.body.copyWith(color: c.subtle, fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 14),
              // The two things you do here, as two equal buttons (as Chat and Follow on others' profiles).
              Row(
                children: [
                  Expanded(child: _EditPill(onTap: () => context.push('/profile/edit'))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _VibePill(
                      vibe: me.vibe,
                      onTap: () => showVibeSheet(context, ref, current: me.vibe?.key),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        tabs: [
          ProfileTab(
            key: const Key('my-tab-posts'),
            icon: VIcons.image,
            label: context.t('userProfile.posts'),
            slivers: (_) => [ProfilePostsList(userId: me.id, isMe: true)],
          ),
          ProfileTab(
            key: const Key('my-tab-tags'),
            icon: VIcons.tag,
            label: context.t('profile.tags'),
            slivers: (_) => [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: _MyTagsCard(me: me, catalog: catalog),
                ),
              ),
            ],
          ),
          ProfileTab(
            key: const Key('my-tab-activity'),
            icon: VIcons.trophy,
            label: context.t('profile.activity'),
            slivers: (_) => [const SliverToBoxAdapter(child: _Activity())],
          ),
        ],
      ),
    );
  }
}

/// "Edit profile" beside the vibe pill, in the same size.
/// The profile's action button shape: 40 tall, rounded, content centred (as the small Chat / Follow).
class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.buttonKey, required this.onTap, required this.color, required this.child, this.border});
  final Key buttonKey;
  final VoidCallback onTap;
  final Color color;
  final Color? border;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Pressable(
      child: GestureDetector(
        key: buttonKey,
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: border == null ? null : Border.all(color: border!),
          ),
          child: child,
        ),
      ),
    ),
  );
}

/// "Edit profile", beside the vibe button.
class _EditPill extends StatelessWidget {
  const _EditPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _ActionButton(
      buttonKey: const Key('profile-edit'),
      onTap: onTap,
      color: c.lav,
      child: IconText(
        VIcons.pen,
        context.t('profile.edit.title'),
        iconColor: c.primaryText,
        style: VibraType.label.copyWith(color: c.primaryText, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Your vibe (or "+ Set your vibe"): opens the vibe sheet.
class _VibePill extends StatelessWidget {
  const _VibePill({required this.vibe, required this.onTap});
  final MeVibe? vibe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = VibraType.label.copyWith(color: c.vibePillText, fontWeight: FontWeight.w800);
    return _ActionButton(
      buttonKey: const Key('profile-vibe'),
      onTap: onTap,
      color: c.card,
      border: c.line,
      child: vibe == null
          ? Text(context.t('profile.vibe.add'), maxLines: 1, overflow: TextOverflow.ellipsis, style: style)
          : VibeLabel(vibeKey: vibe!.key, emoji: vibe!.emoji, label: vibe!.label, iconColor: c.vibePillText, style: style),
    );
  }
}

class _MyTagsCard extends StatefulWidget {
  const _MyTagsCard({required this.me, required this.catalog});
  final Me me;
  final TagCatalogData? catalog;

  /// More tags than this start folded (the profile's Activity and posts stay near the top).
  static const foldAbove = 8;

  @override
  State<_MyTagsCard> createState() => _MyTagsCardState();
}

class _MyTagsCardState extends State<_MyTagsCard> with UiStateMixin {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final me = widget.me;
    final catalog = widget.catalog;
    final fold = !_open && me.tagIds.length > _MyTagsCard.foldAbove;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(context.t('profile.myTags'), style: VibraType.headline.copyWith(color: c.ink)),
              Text(
                ' · ${me.tagIds.length}',
                style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              GestureDetector(
                key: const Key('profile-tags-edit'),
                onTap: () => context.push('/profile/tags'),
                child: Text(
                  context.t('profile.editTags'),
                  style: VibraType.label.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (me.tagIds.isEmpty)
            VibraButton(
              label: context.t('profile.addTags'),
              variant: VibraButtonVariant.ghost,
              icon: const VIcon(VIcons.tag, size: 18),
              onPressed: () => context.push('/profile/tags'),
            )
          else if (catalog != null) ...[
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: fold
                  // Folded: the first rows, fading out into the card.
                  ? ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [c.ink, c.ink, c.ink.withValues(alpha: 0)],
                        stops: const [0, .7, 1],
                      ).createShader(r),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 170),
                        child: ClipRect(
                          child: SingleChildScrollView(
                            physics: const NeverScrollableScrollPhysics(),
                            child: TagsSection(catalog: catalog, tagIds: me.tagIds, isMe: true, privateVisible: me.privateTagsVisible),
                          ),
                        ),
                      ),
                    )
                  : TagsSection(catalog: catalog, tagIds: me.tagIds, isMe: true, privateVisible: me.privateTagsVisible),
            ),
            if (fold)
              Center(
                child: GestureDetector(
                  key: const Key('profile-tags-more'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => ui.update(() => _open = true),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: IconText(
                      VIcons.chev,
                      context.t('profile.seeMore'),
                      trailing: true,
                      iconColor: c.primary,
                      style: VibraType.label.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// The Activity tab: Achievements with "N/8" (E-08) and Verification (G-03). Gifts and Wallet join in phase 2.
class _Activity extends ConsumerWidget {
  const _Activity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final a = ref.watch(achievementsProvider).value;
    final verified = ref.watch(meProvider).value?.me.verified ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            color: c.card,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                InkWell(
                  key: const Key('profile-achievements'),
                  onTap: () => context.push(achievementsRoute),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: context.tones.achievementTint, borderRadius: BorderRadius.circular(11)),
                          child: const VIcon(VIcons.trophy, size: 20, color: AppColors.achievementIcon),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(context.t('achievements.title'), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                        ),
                        if (a != null)
                          Text(
                            '${a.unlocked}/${a.total}',
                            style: VibraType.label.copyWith(color: c.subtle, fontWeight: FontWeight.w600),
                          ),
                        const SizedBox(width: 6),
                        VIcon(VIcons.chev, size: 18, color: c.subtle),
                      ],
                    ),
                  ),
                ),
                // G-03: Get verified (hidden while the feature is off).
                if (ref.watch(configProvider).value?.config.features['verification'] ?? true) ...[
                  Divider(height: 1, thickness: 1, color: c.rowDivider),
                  InkWell(
                    key: const Key('profile-verification'),
                    onTap: () => context.push(verificationRoute),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: c.lav2, borderRadius: BorderRadius.circular(11)),
                            child: const VerifiedBadge(size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(context.t('verification.row'), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                          ),
                          Text(
                            context.t(verified ? 'verification.status.approved' : 'verification.status.none'),
                            style: VibraType.label.copyWith(color: verified ? c.primary : c.subtle, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 6),
                          VIcon(VIcons.chev, size: 18, color: c.subtle),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
