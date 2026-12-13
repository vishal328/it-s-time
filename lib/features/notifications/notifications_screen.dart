// S19 · Notifications (prototype `notifications`): the sub-header with the double tick (mark all read), the chips
// (All, Follows, Likes, Activity, Visitors), then New and Earlier cards. A row shows who (with the
// type's emoji on the avatar), what happened and when; a tap marks it read and opens its screen.
// Broadcasts show their title and text. Follows, likes and visitors arrive with E-10.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../ads/ad_placement.dart';
import '../ads/ad_widgets.dart';
import '../../core/ui/vibra_text_tabs.dart';
import '../../core/analytics/analytics.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/time_ago.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/empty_state.dart';
import '../../core/ui/vibra_scroll_list.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_round_button.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../avatar/vibra_avatar.dart';
import 'notification_settings_screen.dart';
import 'notifications_controller.dart';
import '../../core/ui/ui_state.dart';
import '../../core/ui/entrance.dart';
import '../../core/ui/pressable.dart';

const notificationsRoute = '/notifications';

/// The bell with the unread count (S06 and S08 top bars).
class BellButton extends ConsumerWidget {
  const BellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(unreadNotificationsProvider).value ?? 0;
    return VibraRoundButton(
      key: const Key('bell'),
      icon: VIcons.bell,
      label: context.t('notifications.title'),
      badge: n,
      onTap: () => context.push(notificationsRoute),
    );
  }
}

const _chips = <(GetNotificationsCategory?, String)>[
  (null, 'notifications.all'),
  (GetNotificationsCategory.follows, 'notifications.follows'),
  (GetNotificationsCategory.likes, 'notifications.likes'),
  (GetNotificationsCategory.activity, 'notifications.activity'),
  (GetNotificationsCategory.visitors, 'notifications.visitors'),
];

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> with UiStateMixin {
  GetNotificationsCategory? _category;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final provider = notificationsProvider(_category);
    final async = ref.watch(provider);
    final s = async.value;
    final fresh = s?.items.where((n) => !n.read).toList() ?? const [];
    final old = s?.items.where((n) => n.read).toList() ?? const [];
    return Scaffold(
      // Ads: a banner under the screen (collapses when ads are off).
      bottomNavigationBar: const SafeArea(top: false, child: AdBanner(AdPlacement.bannerNotifications)),
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(
              title: context.t('notifications.title'),
              onBack: () => Navigator.of(context).pop(),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: const Key('notification-settings'),
                    tooltip: context.t('notifySettings.open'),
                    onPressed: () => context.push(notificationSettingsRoute),
                    icon: VIcon(VIcons.gear, size: 22, color: c.muted),
                  ),
                  if (fresh.isNotEmpty)
                    IconButton(
                      key: const Key('mark-all-read'),
                      tooltip: context.t('notifications.markAllRead'),
                      onPressed: () => ref.read(provider.notifier).markRead(),
                      icon: VIcon(VIcons.checkAll, size: 24, color: c.primary),
                    ),
                ],
              ),
            ),
            VibraTextTabs(
              scrollable: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              selected: _chips.indexWhere((x) => x.$1 == _category).clamp(0, _chips.length - 1),
              onSelect: (i) => ui.update(() => _category = _chips[i].$1),
              tabs: [for (final (cat, key) in _chips) VibraTextTab(key: Key('notif-chip-${cat?.value ?? 'all'}'), label: context.t(key))],
            ),
            Expanded(
              child: FadeSwitch(
                state: s == null ? (async.hasError ? 'error' : 'loading') : 'list-${_category?.value ?? 'all'}',
                alignment: Alignment.center,
                child: s == null
                    ? Center(
                        child: async.hasError
                            ? Text(context.t('notifications.loadError'), style: VibraType.body.copyWith(color: c.muted))
                            : const VibraLoader(),
                      )
                    : RefreshIndicator(
                        onRefresh: () {
                          ref.invalidate(unreadNotificationsProvider);
                          return ref.refresh(provider.future);
                        },
                        child: NotificationListener<ScrollNotification>(
                          onNotification: (n) {
                            if (n.metrics.extentAfter < 400) ref.read(provider.notifier).loadMore();
                            return false;
                          },
                          child: EntranceGroup(
                            child: VibraScrollList(
                              bottom: 30,
                              empty: s.items.isEmpty ? const EmptyState('notifications-none', key: Key('notifications-empty')) : null,
                              children: [
                                if (fresh.isNotEmpty) ...[_Group(context.t('notifications.new')), _Card(items: fresh, category: _category)],
                                if (old.isNotEmpty) ...[_Group(context.t('notifications.earlier')), _Card(items: old, category: _category)],
                                if (s.loadingMore)
                                  const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(child: VibraLoader()),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// .gt
class _Group extends StatelessWidget {
  const _Group(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
    child: Text(text.toUpperCase(), style: VibraType.overline.copyWith(color: context.colors.muted)),
  );
}

/// .mcard of rows.
class _Card extends StatelessWidget {
  const _Card({required this.items, required this.category});
  final List<AppNotification> items;
  final GetNotificationsCategory? category;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          for (final (i, n) in items.indexed)
            Entrance(
              index: i,
              child: Column(
                children: [
                  if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                  _Row(n, category: category),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row(this.n, {required this.category});
  final AppNotification n;

  /// The chip the row is shown under (its list is loaded).
  final GetNotificationsCategory? category;

  static const _icon = {'visitors': VIcons.eye, 'likes': VIcons.heartF, 'activity': VIcons.comment, 'follows': VIcons.plus};

  /// What the row is about, by its type (the chip's icon for types not listed).
  static VIconData? _typeIcon(String type) => switch (type) {
    'request.received' || 'request.accepted' => VIcons.chat,
    'social.follow' => VIcons.plus,
    'post.like' => VIcons.heartF,
    'post.comment' || 'post.reply' => VIcons.comment,
    'profile.visitor' => VIcons.eye,
    'achievement.unlocked' => VIcons.trophy,
    'verification.approved' || 'verification.rejected' => VIcons.shield,
    'support.reply' => VIcons.help,
    'report.handled' => VIcons.flag,
    'soulmate.letter' => VIcons.hearts,
    _ => null,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final name = n.actor?.displayName ?? '';
    final others = n.count - 1;
    final String what;
    switch (n.type) {
      case 'request.received':
        what = others > 0 ? context.t('notifications.requestsGrouped', {'n': '$others'}) : context.t('notifications.request');
      case 'request.accepted':
        what = context.t('notifications.accepted');
      case 'social.follow':
        what = others > 0 ? context.t('notifications.followsGrouped', {'n': '$others'}) : context.t('notifications.follow');
      case 'post.like':
        what = others > 0 ? context.t('notifications.likesGrouped', {'n': '$others'}) : context.t('notifications.like');
      case 'post.comment':
        what = context.t('notifications.comment', {'text': n.body ?? ''});
      case 'post.reply':
        what = context.t('notifications.reply', {'text': n.body ?? ''});
      case 'profile.visitor':
        what = n.count > 1 ? context.t('notifications.visitorsMany', {'n': '${n.count}'}) : context.t('notifications.visitor');
      case 'achievement.unlocked':
        what = context.t('notifications.achievement', {'name': n.body ?? ''});
      case 'verification.approved':
        what = context.t('notifications.verificationApproved');
      case 'verification.rejected':
        what = context.t('notifications.verificationRejected', {'reason': n.body ?? ''});
      case 'support.reply':
        what = context.t('notifications.supportReply', {'subject': n.body ?? ''});
      case 'report.handled':
        what = context.t('notifications.reportHandled');
      case 'soulmate.letter':
        what = context.t('notifications.soulmate', {'letter': n.body ?? ''});
      default:
        what = n.body ?? '';
    }
    final broadcast = n.actor == null;
    return Pressable.row(
      child: Material(
        color: n.read ? c.card : context.tones.notificationUnreadBg,
        child: InkWell(
          key: Key('notif-${n.id}'),
          onTap: () {
            if (!n.read) ref.read(notificationsProvider(category).notifier).markRead([n.id]);
            // H-04: opening a campaign row counts as opening the campaign (same event as its push).
            if (n.campaignId case final String id) {
              ref.read(analyticsProvider).track('push.opened', {'type': 'campaign', 'campaignId': id, 'from': 'inbox'});
            }
            context.push(n.route);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (broadcast)
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle),
                          // A row with no person (an achievement, a visit, an announcement) shows what it is about.
                          child: VIcon(_typeIcon(n.type) ?? VIcons.megaphone, size: 22, color: c.onPrimary),
                        )
                      else
                        VibraAvatar(AvatarConfig.fromJson(n.actor!.avatar.toJson()), size: 48),
                      if (!broadcast)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.card,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: c.shadow, blurRadius: 4, offset: const Offset(0, 1))],
                            ),
                            child: VIcon(_typeIcon(n.type) ?? _icon[n.category.value] ?? VIcons.bell, size: 12, color: c.primary),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: broadcast ? (n.title ?? '') : name,
                              style: VibraType.note.copyWith(color: c.ink, fontWeight: FontWeight.w800),
                            ),
                            TextSpan(text: broadcast ? '\n$what' : ' $what'),
                          ],
                        ),
                        style: VibraType.note.copyWith(color: c.ink),
                      ),
                      Text(timeAgo(L10nScope.of(context), n.createdAt, DateTime.now()), style: VibraType.caption.copyWith(color: c.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
