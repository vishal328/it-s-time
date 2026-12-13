// S18 · Profile visitors (prototype `visitors`): sub header, the Viewed me / My views segment and a
// card of rows (avatar, name, "via Discover · 6 hours ago", "2× visits" when more than one day).
// Visible to everyone in phase 1: the VIP card, blurred rows and the ad reveal come with M-05/M-06.
import 'package:flutter/material.dart';

import '../../../core/ui/empty_state.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/time_ago.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../../avatar/vibra_avatar.dart';
import '../../../core/providers.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/visitors_controller.dart';
import '../../../core/ui/entrance.dart';
import '../../../core/ui/pressable.dart';

/// The S18 route for a tab.
String visitorsRoute(VisitsKind kind) => kind == VisitsKind.viewedMe ? '/profile/visitors' : '/profile/views';

class VisitorsScreen extends ConsumerWidget {
  const VisitorsScreen({super.key, required this.kind});
  final VisitsKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(visitsProvider(kind));
    final s = async.value;

    Widget body;
    if (s == null) {
      body = Center(
        child: async.hasError
            ? VibraButton(
                label: context.t('common.retry'),
                variant: VibraButtonVariant.ghost,
                expand: false,
                onPressed: () => ref.invalidate(visitsProvider(kind)),
              )
            : const VibraLoader(),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () => ref.refresh(visitsProvider(kind).future),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 600) ref.read(visitsProvider(kind).notifier).loadMore();
            return false;
          },
          child: EntranceGroup(
            child: ListView(
              key: const Key('visits-list'),
              padding: const EdgeInsets.only(bottom: 30),
              children: [
                if (s.items.isEmpty && s.locked == 0)
                  // The same illustrated empty state as the rest of the app, with a line on what shows here.
                  EmptyState(
                    'followers-none',
                    key: const Key('visits-empty'),
                    textId: kind == VisitsKind.viewedMe ? 'visitors-none' : 'myviews-none',
                  )
                else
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
                                _VisitRow(item: item),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                // Ads on: more visitors behind a rewarded ad.
                if (s.locked > 0) _LockedVisitors(locked: s.locked),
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
                        onPressed: () => ref.read(visitsProvider(kind).notifier).loadMore(),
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
            VibraSubHeader(title: context.t('visitors.title'), onBack: () => context.canPop() ? context.pop() : context.go('/')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: VibraSegment<VisitsKind>(
                options: [(VisitsKind.viewedMe, context.t('visitors.viewedMe')), (VisitsKind.myViews, context.t('visitors.myViews'))],
                selected: kind,
                onChanged: (k) {
                  if (k != kind) context.replace(visitorsRoute(k));
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FadeSwitch(
                state: s == null ? (async.hasError ? 'error' : 'loading') : 'list',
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

class _VisitRow extends StatelessWidget {
  const _VisitRow({required this.item});
  final VisitItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L10nScope.of(context);
    final when = timeAgo(l, item.lastViewedAt, DateTime.now());
    final line = item.via == null ? when : l.t('visitors.via', {'source': l.t('visitors.source.${item.via!.value}'), 'when': when});
    return Pressable.row(
      child: InkWell(
        key: Key('visit-row-${item.id}'),
        onTap: () => context.push('/users/${item.id}?via=visitors'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              VibraAvatar(AvatarConfig.fromJson(item.avatar.toJson()), size: 48),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.displayName ?? '',
                      style: VibraType.bodyStrong.copyWith(color: c.ink, fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      line,
                      style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              if (item.count > 1) ...[
                const SizedBox(width: 8),
                VibraTag(label: l.t('visitors.visits', {'n': '${item.count}'}), small: true),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Viewed me with ads on: how many more people viewed you, and a rewarded ad to see a few of them.
class _LockedVisitors extends ConsumerWidget {
  const _LockedVisitors({required this.locked});
  final int locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final perAd = ref.watch(configProvider.select((v) => v.value?.config.ads?.visitorsPerAd ?? 3));
    final more = perAd < locked ? perAd : locked;
    return Container(
      key: const Key('visitors-locked'),
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: c.primary.withValues(alpha: .12), shape: BoxShape.circle),
            child: Center(child: VIcon(VIcons.lock, size: 26, color: c.primary)),
          ),
          const SizedBox(height: 10),
          Text(
            context.t('visitors.locked', {'n': '$locked'}),
            textAlign: TextAlign.center,
            style: VibraType.bodyStrong.copyWith(color: c.ink),
          ),
          const SizedBox(height: 14),
          VibraButton(
            key: const Key('visitors-unlock'),
            label: context.t('visitors.unlock', {'n': '$more'}),
            variant: VibraButtonVariant.gradient,
            icon: VIcon(VIcons.play, size: 20, color: c.onPrimary),
            onPressed: () async {
              final none = context.t('ads.rewardNone');
              final limit = context.t('visitors.unlockLimit');
              final why = await ref.read(visitsProvider(VisitsKind.viewedMe).notifier).unlockMore();
              if (why != null && context.mounted) VibraToast.show(context, why == 'limit' ? limit : none);
            },
          ),
        ],
      ),
    );
  }
}
