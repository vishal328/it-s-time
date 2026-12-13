// S06 · Discover (prototype `discover`): "N active now" over the title, the filter button with its
// count, the active-filter chips with Clear, one card of people (avatar with the live online dot,
// "Name, age", gender sign, flag, then 📍 city with Nearby, else the vibe, else the bio, and
// "🎯 N tags in common"), the empty state with Clear filter, the "Add tags" hint, and the vibe button.
// The list pages as it scrolls and refreshes on pull. "👋 Hi" starts or opens the chat (C-04); the bell
// comes with notifications.
import '../../ads/ad_placement.dart';
import '../../ads/ad_widgets.dart';
import '../../ads/ads_controller.dart';
import '../../../core/ui/vibra_text_tabs.dart';
import '../../../core/ui/vibe_icon.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../notifications/notifications_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/vibra_scroll_list.dart';
import '../../../core/ui/gender_sign.dart';
import '../../../core/ui/scroll_fab.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_round_button.dart';
import '../../../core/providers.dart';
import '../../avatar/vibra_avatar.dart';
import '../../chats/presentation/conversation_screen.dart';
import '../../profile/data/me_controller.dart';
import '../../profile/presentation/vibe_sheet.dart';
import '../data/discover_controller.dart';
import '../data/discover_filters.dart';
import '../../match/match_screen.dart';
import 'discover_filter_sheet.dart';
import 'today_picks.dart';
import '../data/picks_controller.dart';
import '../../../core/ui/icon_text.dart';
import '../../../core/ui/verified_badge.dart';
import '../../announcements/announcements.dart';
import '../../../core/ui/entrance.dart';
import '../../../core/ui/pressable.dart';

class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key});

  Future<DiscoverState> _refresh(WidgetRef ref) {
    ref.invalidate(discoverActiveNowProvider);
    ref.invalidate(dailyPicksProvider);
    return ref.refresh(discoverProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    ref.listen(filterSheetRequestProvider, (_, _) => showDiscoverFilterSheet(context, ref));
    final filters = ref.watch(discoverFiltersProvider).value ?? DiscoverFilters.initial;
    final adsOn = ref.watch(adsControllerProvider.select((a) => a.on));
    ref.watch(configProvider.select((v) => v.value?.config.ads));
    final adEvery = ref.read(adsControllerProvider.notifier).nativeEvery(AdPlacement.nativeDiscover);
    final async = ref.watch(discoverProvider);
    final activeNow = ref.watch(discoverActiveNowLiveProvider);
    // Only what this screen shows of your profile: a profile refresh with nothing new here does not
    // rebuild the list.
    final noTags = ref.watch(meProvider.select((m) => m.value?.me.tagIds.isEmpty)) ?? false;
    final nf = filters.activeCount;
    void clear() => ref.read(discoverFiltersProvider.notifier).apply(DiscoverFilters.initial);

    final s = async.value;
    Widget list;
    if (s == null) {
      list = Center(
        child: async.hasError
            ? Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.t('discover.loadError'),
                      textAlign: TextAlign.center,
                      style: VibraType.body.copyWith(color: c.muted),
                    ),
                    const SizedBox(height: 12),
                    VibraButton(
                      label: context.t('common.retry'),
                      variant: VibraButtonVariant.ghost,
                      expand: false,
                      onPressed: () => ref.invalidate(discoverProvider),
                    ),
                  ],
                ),
              )
            : const VibraLoader(),
      );
    } else {
      list = RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 600) ref.read(discoverProvider.notifier).loadMore();
            return false;
          },
          child: EntranceGroup(
            child: VibraScrollList(
              key: const Key('discover-list'),
              bottom: 96,
              empty: s.items.isEmpty
                  ? EmptyState(
                      'discover-none',
                      action: VibraButton(
                        key: const Key('discover-clear-filter'),
                        label: context.t('discover.clearFilter'),
                        variant: VibraButtonVariant.ghost,
                        expand: false,
                        onPressed: clear,
                      ),
                    )
                  : null,
              children: [
                // H-06: the Discover banner slot.
                const AnnouncementBanner(MeAnnouncementsItemSlot.discover),
                // R-02: today's picks, over the list (only with no filters applied: it is not filtered).
                if (nf == 0) const Entrance(index: 0, child: TodayPicks()),
                if (s.items.isNotEmpty)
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
                        for (final (i, p) in s.items.indexed)
                          Entrance(
                            index: i + 1,
                            child: Column(
                              children: [
                                if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                                _PersonRow(person: p, nearby: filters.nearby),
                                // Ads: a small native row every ads.nativeEvery people.
                                if (adsOn && (i + 1) % adEvery == 0 && i + 1 < s.items.length) ...[
                                  Divider(height: 1, thickness: 1, color: c.rowDivider),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                                    child: AdNative(AdPlacement.nativeDiscover, small: true, key: ValueKey('ad-row-$i')),
                                  ),
                                ],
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
                        onPressed: () => ref.read(discoverProvider.notifier).loadMore(),
                      ),
                    ),
                  ),
                if (noTags)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      key: const Key('discover-add-tags'),
                      onTap: () => context.push('/profile/tags'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        child: IconText(
                          VIcons.bulb,
                          context.t('discover.addTags'),
                          style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w700),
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

    return Scaffold(
      backgroundColor: c.bg,
      // The vibe button floats above the tab bar (Home lets content run behind it) and steps aside
      // while scrolling down the list, so it never covers a row's Hi.
      body: ScrollFab(
        fab: const _VibeButton(),
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // .top
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            // "N active now" when anyone is; otherwise what the list is for (never "0 active now").
                            (activeNow ?? 0) > 0 ? context.t('discover.activeNow', {'n': '$activeNow'}) : context.t('discover.subtitle'),
                            key: const Key('discover-active-now'),
                            style: VibraType.bodySmall.copyWith(color: c.muted),
                          ),
                          Text(context.t('discover.title'), style: VibraType.titleLarge.copyWith(color: c.ink)),
                        ],
                      ),
                    ),
                    VibraRoundButton(
                      key: const Key('discover-filter'),
                      icon: VIcons.filter,
                      label: context.t('discover.filter'),
                      badge: nf,
                      onTap: () => showDiscoverFilterSheet(context, ref),
                    ),
                    const SizedBox(width: 8),
                    const BellButton(),
                  ],
                ),
              ),
              // G-01: the way into S32 (prototype v4's Vibe Match and Tag Match tiles, lost in v5).
              // The text tabs: this list ("For You"), then Vibe Match and Tag Match, which open S32.
              VibraTextTabs(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                selected: 0,
                onSelect: (i) {
                  if (i == 1) context.push(matchRoute(MatchMode.vibe));
                  if (i == 2) context.push(matchRoute(MatchMode.tags));
                },
                tabs: [
                  VibraTextTab(key: const Key('discover-for-you'), label: context.t('explore.forYou')),
                  VibraTextTab(key: const Key('discover-vibe-match'), label: context.t('match.vibe')),
                  VibraTextTab(key: const Key('discover-tag-match'), label: context.t('match.tags')),
                ],
              ),
              if (nf > 0) _ActiveFilters(filters: filters, onClear: clear),
              Expanded(
                child: FadeSwitch(
                  state: s == null ? (async.hasError ? 'error' : 'loading') : 'list-${filters.hashCode}',
                  alignment: Alignment.center,
                  child: list,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The applied filters as soft chips, then "✕ Clear" (prototype filterSummary()).
class _ActiveFilters extends ConsumerWidget {
  const _ActiveFilters({required this.filters, required this.onClear});
  final DiscoverFilters filters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = filterSummary(context, ref, filters);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VibraChipRow(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          for (final l in labels) VibraChip(label: l, selected: true, soft: true, compact: true),
          VibraChip(key: const Key('discover-clear'), label: context.t('discover.clear'), compact: true, onTap: onClear),
        ],
      ),
    );
  }
}

class _PersonRow extends ConsumerWidget {
  const _PersonRow({required this.person, required this.nearby});
  final DiscoverPerson person;
  final bool nearby;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final p = person;
    final online = ref.watch(isOnlineProvider(p.id));
    final city = p.city;
    final showCity = nearby && city != null && city.isNotEmpty;
    final sub = showCity
        ? context.t('discover.city', {'city': city})
        : p.vibe != null
        ? p.vibe!.label
        : (p.bio ?? '').replaceAll('\n', ' ');
    final g = GenderSign.codeOf(p.gender);
    final n = p.commonTagCount;
    return Pressable.row(
      child: InkWell(
        key: Key('discover-row-${p.id}'),
        onTap: () => context.push('/users/${p.id}?via=discover'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: 58, online: online),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.age == null ? (p.displayName ?? '') : '${p.displayName ?? ''}, ${p.age}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: VibraType.button.copyWith(color: c.ink),
                          ),
                        ),
                        if (p.verified) ...[const SizedBox(width: 5), const VerifiedBadge()],
                        if (g != null) ...[const SizedBox(width: 5), GenderSign(g)],
                        if (p.country != null) ...[const SizedBox(width: 5), Text(p.country!.flag, style: VibraType.label)],
                      ],
                    ),
                    if (sub.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: showCity
                            ? IconText(
                                VIcons.pin,
                                sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: VibraType.bodySmall.copyWith(color: c.muted),
                              )
                            : p.vibe != null
                            ? VibeLabel(
                                vibeKey: p.vibe!.key,
                                emoji: p.vibe!.emoji,
                                label: sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: VibraType.bodySmall.copyWith(color: c.muted),
                              )
                            : Text(
                                sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: VibraType.bodySmall.copyWith(color: c.muted),
                              ),
                      ),
                    if (n > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: IconText(
                          VIcons.target,
                          n == 1 ? context.t('discover.commonOne') : context.t('discover.common', {'n': '$n'}),
                          style: VibraType.micro.copyWith(color: AppColors.commonCardText, fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ),
              if (ref.watch(configProvider).value?.config.features['chat'] ?? true) ...[const SizedBox(width: 8), HiButton(userId: p.id)],
            ],
          ),
        ),
      ),
    );
  }
}

/// .vibe-fab: 58 px gradient circle; your vibe's emoji with a small "+", or a plus.
class _VibeButton extends ConsumerWidget {
  const _VibeButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // Rebuilt when your vibe changes, not on every profile refresh.
    ref.watch(meProvider.select((m) => '${m.value?.me.vibe?.key}|${m.value?.me.vibe?.emoji}'));
    final vibe = ref.read(meProvider).value?.me.vibe;
    return Semantics(
      button: true,
      label: context.t('discover.vibe'),
      child: GestureDetector(
        key: const Key('discover-vibe'),
        onTap: () => showVibeSheet(context, ref, current: vibe?.key),
        child: Container(
          width: 58,
          height: 58,
          decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle, boxShadow: [AppColors.vibeFabShadow]),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (vibe == null)
                VIcon(VIcons.plus, size: 28, color: c.onPrimary)
              else ...[
                VibeGlyph(vibeKey: vibe.key, emoji: vibe.emoji, size: 28, color: c.onPrimary),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.onPrimary,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: c.ink.withValues(alpha: .15), blurRadius: 6, offset: const Offset(0, 2))],
                    ),
                    child: VIcon(VIcons.plus, size: 14, color: c.primary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
