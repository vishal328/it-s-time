// S14 · My profile (prototype `myprofile`): the gradient hero with the edit button, the avatar with
// its edit badge (Avatar Studio), name, @username · country, bio, the vibe pill (vibe sheet), stat
// cards, My tags and My posts (E-04). Settings, the bell, Activity rows and VIP appear with their tickets.
import '../../../core/ui/vibe_icon.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/status_bar_scrim.dart';

import 'package:flutter/material.dart';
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
import '../../explore/data/posts_controller.dart';
import '../../explore/presentation/explore_screen.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/icon_text.dart';
import 'my_posts_carousel.dart';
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
    final topInset = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: c.bg,
      // The gradient header runs behind the clock; once it has scrolled away, a band keeps the clock
      // off the tags and posts.
      body: StatusBarScrim(
        showAfter: 116,
        // The hero's gradient down to its rounded corners (70 - 34 below the 42 px buttons).
        header: (decoration: const BoxDecoration(gradient: AppColors.gradient), height: topInset + 82),
        child: RefreshIndicator(
          color: c.primary,
          onRefresh: () => ref.read(meProvider.notifier).sync(),
          child: ListView(
            // Clear of the floating tab bar.
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
            children: [
              // .hero: gradient, 0 0 34 34 radius, 70 px below the bar for the avatar to overlap.
              Container(
                padding: EdgeInsets.fromLTRB(16, topInset + 4, 16, 70),
                decoration: const BoxDecoration(
                  gradient: AppColors.gradient,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
                ),
                // Only Settings up here: "Edit profile" sits with the vibe under the name, and the avatar's
                // own badge opens Avatar Studio (one way in to each, no two look-alike pencils).
                child: Row(
                  children: [
                    const Spacer(),
                    // .rb gear (S24 Settings).
                    _HeroButton(
                      key: const Key('profile-settings'),
                      icon: VIcons.gear,
                      label: context.t('settings.open'),
                      onTap: () => context.push(settingsRoute),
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
                      Semantics(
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
                                  border: Border.all(color: c.bg, width: 5),
                                ),
                                child: VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 116),
                              ),
                              Positioned(
                                right: 4,
                                bottom: 4,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: c.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: c.bg, width: 3),
                                  ),
                                  alignment: Alignment.center,
                                  child: VIcon(VIcons.sparkle, size: 15, color: c.onPrimary),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              me.displayName ?? context.t('profile.you'),
                              style: VibraType.titleMedium.copyWith(color: c.ink),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          if (me.verified) ...[const SizedBox(width: 8), const VerifiedBadge(size: 20)],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ['@${me.handle ?? ''}', if (me.country != null) '${me.country!.name} ${me.country!.flag}'].join(' · '),
                        style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                      if (me.bio != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          me.bio!,
                          style: VibraType.bodyLarge.copyWith(color: c.ink),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _VibePill(
                            vibe: me.vibe,
                            onTap: () => showVibeSheet(context, ref, current: me.vibe?.key),
                          ),
                          _EditPill(onTap: () => context.push('/profile/edit')),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          for (final (i, (n, key, route)) in [
                            (me.counters.followers, 'profile.followers', followsRoute(me.id, FollowListKind.followers)),
                            (me.counters.following, 'profile.following', followsRoute(me.id, FollowListKind.following)),
                            (me.counters.visitors, 'profile.visitors', visitorsRoute(VisitsKind.viewedMe)),
                          ].indexed) ...[
                            if (i > 0) const SizedBox(width: 10),
                            Expanded(
                              child: _StatCard(
                                key: Key('my-stat-$i'),
                                value: n,
                                label: context.t(key),
                                badge: i == 2 ? me.newVisitors : 0,
                                onTap: () => context.push(route),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),
                      _MyTagsCard(me: me, catalog: catalog),
                    ],
                  ),
                ),
              ),
              // E-08: Activity (Achievements), then E-04: My posts (under the same overlap as above).
              Transform.translate(
                offset: const Offset(0, -62),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Activity(),
                    _MyPosts(meId: me.id),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
        child: VIcon(icon, size: 20, color: context.colors.onPrimary),
      ),
    ),
  );
}

/// "Edit profile" beside the vibe pill, in the same size.
class _EditPill extends StatelessWidget {
  const _EditPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: const Key('profile-edit'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(color: c.lav, borderRadius: BorderRadius.circular(8)),
          child: IconText(
            VIcons.pen,
            context.t('profile.edit.title'),
            iconColor: c.primaryText,
            style: VibraType.bodySmall.copyWith(color: c.primaryText, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

class _VibePill extends StatelessWidget {
  const _VibePill({required this.vibe, required this.onTap});
  final MeVibe? vibe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      key: const Key('profile-vibe'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: c.vibePillBg, borderRadius: BorderRadius.circular(8)),
        child: vibe == null
            ? Text(
                context.t('profile.vibe.add'),
                style: VibraType.bodySmall.copyWith(color: c.vibePillText, fontWeight: FontWeight.w800),
              )
            : VibeLabel(
                vibeKey: vibe!.key,
                emoji: vibe!.emoji,
                label: vibe!.label,
                iconColor: c.vibePillText,
                style: VibraType.bodySmall.copyWith(color: c.vibePillText, fontWeight: FontWeight.w800),
              ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({super.key, required this.value, required this.label, this.badge = 0, this.onTap});
  final int value;
  final String label;

  /// New since last opened (the pink count, as on the tab bar).
  final int badge;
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
    final withBadge = badge <= 0
        ? card
        : Stack(
            clipBehavior: Clip.none,
            // The card keeps the full width of its column.
            fit: StackFit.passthrough,
            children: [
              card,
              Positioned(
                top: -5,
                right: -3,
                child: Semantics(
                  label: context.t('visitors.newBadge', {'n': '$badge'}),
                  child: Container(
                    key: const Key('visitors-badge'),
                    constraints: const BoxConstraints(minWidth: 20),
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.pink,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: c.bg, width: 2),
                    ),
                    child: Text(badge > 99 ? '99+' : '$badge', style: VibraType.badge.copyWith(color: c.onPrimary)),
                  ),
                ),
              ),
            ],
          );
    return onTap == null
        ? withBadge
        : Semantics(
            button: true,
            child: GestureDetector(onTap: onTap, child: withBadge),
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

/// .gt "My posts" with "+ New", then your posts as a swipe carousel (newest first, paged), or the empty state.
class _MyPosts extends ConsumerWidget {
  const _MyPosts({required this.meId});
  final String meId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final source = UserPostsSource(meId);
    final s = ref.watch(postListProvider(source)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(context.t('profile.myPosts').toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
              ),
              GestureDetector(
                key: const Key('my-saved'),
                onTap: () => context.push(savedRoute),
                child: IconText(
                  VIcons.save,
                  context.t('profile.saved'),
                  style: VibraType.bodySmall.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                key: const Key('my-posts-new'),
                onTap: () => context.push(createPostRoute),
                child: Text(
                  context.t('profile.newPost'),
                  style: VibraType.bodySmall.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        if (s == null)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: VibraLoader()),
          )
        else if (s.items.isEmpty)
          const EmptyState('myposts-none', key: Key('myposts-empty'))
        else
          MyPostsCarousel(posts: s.items, hasMore: s.hasMore, onLoadMore: () => ref.read(postListProvider(source).notifier).loadMore()),
      ],
    );
  }
}

/// .gt "Activity" and its card: Achievements with "N/8" (E-08) and Verification (G-03). Gifts and Wallet join in phase 2.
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
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: Text(context.t('profile.activity').toUpperCase(), style: VibraType.overline.copyWith(color: c.muted)),
        ),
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
