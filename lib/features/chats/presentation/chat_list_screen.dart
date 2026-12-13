// S11 · Chats (prototype `chatlist`): "N new" over the title, search (on the server, debounced), the
// requests banner, All and Unread chips, and one card of chats: avatar with the live online dot,
// name, flag and 📌, the last message ("You: " for yours, "📷 Photo" for photos; bold when unread),
// the time and the pink unread count. Pinned first. Opens from Drift at once, offline too, and
// updates live (message.new). SOULMATE (E-09): an 8-segment progress under each chat, the badge once
// complete, and the Soulmates chip (hidden when the feature is off or you hid it). The support button
// (S-04) and the ad (phase 2) come with their tickets. A row opens the conversation (S13).
import 'streak_badge.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/time_ago.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/vibra_scroll_list.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_text_tabs.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_search_field.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/chats_controller.dart';
import 'chat_actions.dart';
import 'conversation_screen.dart';
import 'soulmate_widgets.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';
import '../../../core/ui/verified_badge.dart';
import '../../announcements/announcements.dart';
import '../../../core/ui/entrance.dart';
import '../../../core/ui/pressable.dart';

/// Where a chat row goes: the conversation (S13).
String chatRowRoute(ChatListItem c) => chatRoute(c.id);

class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> with UiStateMixin {
  /// All, Unread or Soulmates.
  String _filter = 'all';
  String _q = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) ui.update(() => _q = v.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final async = ref.watch(chatListProvider);
    final requests = ref.watch(requestsProvider).value ?? const [];
    final badge = ref.watch(chatBadgeProvider);
    final s = async.value;

    Widget body;
    Widget? empty;
    // Which state the body shows: it crossfades when this changes.
    Object bodyState;
    if (_q.isNotEmpty) {
      final found = ref.watch(chatSearchProvider(_q));
      bodyState = found.isLoading ? 'search-loading' : 'search';
      body = found.when(
        data: (items) => items.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  context.t('chats.noResults', {'q': _q}),
                  textAlign: TextAlign.center,
                  style: VibraType.body.copyWith(color: c.muted),
                ),
              )
            : _ChatCard(items: items),
        loading: () => const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: VibraLoader()),
        ),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            context.t('chats.loadError'),
            textAlign: TextAlign.center,
            style: VibraType.body.copyWith(color: c.muted),
          ),
        ),
      );
    } else if (s == null) {
      bodyState = async.hasError ? 'error' : 'loading';
      body = Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: async.hasError
              ? Column(
                  children: [
                    Text(
                      context.t('chats.loadError'),
                      textAlign: TextAlign.center,
                      style: VibraType.body.copyWith(color: c.muted),
                    ),
                    const SizedBox(height: 12),
                    VibraButton(
                      label: context.t('common.retry'),
                      variant: VibraButtonVariant.ghost,
                      expand: false,
                      onPressed: () => ref.invalidate(chatListProvider),
                    ),
                  ],
                )
              : const VibraLoader(),
        ),
      );
    } else {
      final items = switch (_filter) {
        'unread' => s.items.where((x) => x.unreadCount > 0).toList(),
        'soul' => s.items.where((x) => (x.soulmateLetters ?? 0) >= 8).toList(),
        _ => s.items,
      };
      // Unread and Soulmates filter the chats loaded so far: while that leaves the page short and more
      // chats exist, the next page loads on its own (no scroll would ask for it).
      if (_filter != 'all' && items.length < 12 && s.hasMore && !s.loadingMore && !s.moreError) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.read(chatListProvider.notifier).loadMore();
        });
      }
      bodyState = items.isNotEmpty ? 'list-$_filter' : 'empty-$_filter';
      body = items.isNotEmpty
          ? _ChatCard(items: items)
          : _filter == 'soul'
          ? Padding(
              key: const Key('no-soulmates'),
              padding: const EdgeInsets.all(32),
              child: Text(
                context.t('chats.noSoulmates'),
                textAlign: TextAlign.center,
                style: VibraType.body.copyWith(color: c.muted),
              ),
            )
          : const SizedBox.shrink();
      if (items.isEmpty && _filter != 'soul') empty = const EmptyState('chats-none');
    }

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(requestsProvider);
            await ref.read(chatListProvider.notifier).refresh();
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (_q.isEmpty && n.metrics.extentAfter < 600) ref.read(chatListProvider.notifier).loadMore();
              return false;
            },
            child: VibraScrollList(
              key: const Key('chat-list'),
              bottom: 30,
              empty: empty,
              children: [
                // .top
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        badge > 0 ? context.t('chats.new', {'n': '$badge'}) : context.t('chats.subtitle'),
                        key: const Key('chats-new'),
                        style: VibraType.bodySmall.copyWith(color: c.muted),
                      ),
                      Text(context.t('chats.title'), style: VibraType.titleLarge.copyWith(color: c.ink)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: VibraSearchField(key: const Key('chat-search'), hint: context.t('chats.search'), onChanged: _search),
                ),
                if (requests.isNotEmpty && _q.isEmpty) _RequestsBanner(count: requests.length),
                if (_q.isEmpty)
                  Builder(
                    builder: (context) {
                      // Text tabs: All · Unread (with how many) · Soulmates (when any chat has the bar).
                      final soul = s?.items.any((x) => x.soulmateLetters != null) ?? false;
                      final keys = ['all', 'unread', if (soul) 'soul'];
                      return VibraTextTabs(
                        padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                        selected: keys.indexOf(_filter).clamp(0, keys.length - 1),
                        onSelect: (i) => ui.update(() => _filter = keys[i]),
                        tabs: [
                          VibraTextTab(key: const Key('chats-all'), label: context.t('chats.all')),
                          VibraTextTab(
                            key: const Key('chats-unread'),
                            label: context.t('chats.unread'),
                            count: s?.items.where((x) => x.unreadCount > 0).length ?? 0,
                          ),
                          if (soul) VibraTextTab(key: const Key('chats-soulmates'), label: context.t('chats.soulmates')),
                        ],
                      );
                    },
                  ),
                // H-06: the Chat list banner slot.
                const AnnouncementBanner(MeAnnouncementsItemSlot.chats),
                FadeSwitch(state: bodyState, child: body),
                if (s?.loadingMore ?? false)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: VibraLoader()),
                  ),
                if ((s?.moreError ?? false) && _q.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: VibraButton(
                        key: const Key('chats-more-retry'),
                        label: context.t('common.retry'),
                        variant: VibraButtonVariant.ghost,
                        expand: false,
                        onPressed: () => ref.read(chatListProvider.notifier).retryMore(),
                      ),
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

/// .req-banner: 📨, "N message requests", "From people you don't follow", chevron.
class _RequestsBanner extends StatelessWidget {
  const _RequestsBanner({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Material(
        color: context.tones.requestBannerBg,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          key: const Key('requests-banner'),
          borderRadius: BorderRadius.circular(22),
          onTap: () => context.push('/requests'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                VIcon(VIcons.mail, size: 24, color: context.tones.requestBannerText),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count == 1 ? context.t('chats.requestBannerOne') : context.t('chats.requestBanner', {'n': '$count'}),
                        style: VibraType.bodyStrong.copyWith(color: context.tones.requestBannerText),
                      ),
                      Text(
                        context.t('chats.requestBannerBody'),
                        style: VibraType.bodySmall.copyWith(color: context.tones.requestBannerMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                VIcon(VIcons.chev, size: 20, color: context.tones.requestBannerMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatCard extends StatelessWidget {
  const _ChatCard({required this.items});
  final List<ChatListItem> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // A clean list on the page (no boxed card); hairlines start under the names, as in iOS lists.
    return EntranceGroup(
      child: Column(
        children: [
          for (final (i, chat) in items.indexed)
            Entrance(
              index: i,
              child: Column(
                children: [
                  if (i > 0) Divider(height: 1, thickness: 1, indent: 20 + 56 + 14, endIndent: 20, color: c.rowDivider),
                  _ChatRow(chat: chat),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ChatRow extends ConsumerWidget {
  const _ChatRow({required this.chat});
  final ChatListItem chat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final online = ref.watch(isOnlineProvider(chat.other.id));
    final last = chat.lastMessage;
    final unread = chat.unreadCount > 0;
    final muted = isMuted(chat.mutedUntil);
    final mine = last != null && last.state != null;
    String preview;
    // The icon the prototype showed as an emoji (photo, voice note, "Say hi").
    VIconData? previewIcon;
    var iconAfter = false;
    if (last == null) {
      final request = chat.status == ChatListItemStatus.request;
      preview = request ? context.t('chats.requestSent') : context.t('chats.sayHi');
      if (!request) (previewIcon, iconAfter) = (VIcons.wave, true);
    } else {
      final unsent = last.unsent ?? false;
      final text = switch (last.kind) {
        _ when unsent => context.t(mine ? 'conversation.unsentMine' : 'conversation.unsent'),
        ChatListItemLastMessageKind.image => context.t('chats.photo'),
        ChatListItemLastMessageKind.voice => context.t('chats.voice'),
        _ => (last.text ?? '').replaceAll('\n', ' '),
      };
      previewIcon = switch (last.kind) {
        _ when unsent => VIcons.block,
        ChatListItemLastMessageKind.image => VIcons.camera,
        ChatListItemLastMessageKind.voice => VIcons.mic,
        _ => null,
      };
      preview = mine && !unsent ? context.t('chats.you', {'text': text}) : text;
    }
    return Pressable.row(
      child: InkWell(
        key: Key('chat-row-${chat.id}'),
        onTap: () => context.push(chatRowRoute(chat)),
        onLongPress: () => showChatActions(context, ref, chat),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          // The time and badge sit at the top (align-self: flex-start); the rest is centred.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: VibraAvatar(AvatarConfig.fromJson(chat.other.avatar.toJson()), size: 56, online: online)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              chat.other.displayName ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: VibraType.button.copyWith(color: c.ink),
                            ),
                          ),
                          if (chat.other.verified) ...[const SizedBox(width: 5), const VerifiedBadge(size: 15)],
                          if (chat.other.flag != null) ...[const SizedBox(width: 6), Text(chat.other.flag!, style: VibraType.bodySmall)],
                          if (chat.streak case final st?) ...[
                            const SizedBox(width: 6),
                            StreakBadge(key: Key('streak-${chat.id}'), days: st.days, atRisk: st.atRisk),
                          ],
                          if ((chat.soulmateLetters ?? 0) >= 8) ...[const SizedBox(width: 6), SoulBadge(key: Key('soul-badge-${chat.id}'))],
                          if (chat.pinned) ...[
                            const SizedBox(width: 6),
                            Semantics(
                              label: context.t('chats.pinned'),
                              child: VIcon(VIcons.pushpin, key: const Key('chat-pinned'), size: 14, color: c.muted),
                            ),
                          ],
                          if (muted) ...[
                            const SizedBox(width: 6),
                            Semantics(
                              label: context.t('chats.muted'),
                              child: VIcon(VIcons.bellOff, key: Key('chat-muted-${chat.id}'), size: 14, color: c.muted),
                            ),
                          ],
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          children: [
                            // My last message: one tick sent, two delivered, two in brand colour read.
                            if (mine) ...[
                              VIcon(
                                last.state == ChatListItemLastMessageState.sent ? VIcons.check : VIcons.checkAll,
                                key: Key('chat-ticks-${chat.id}'),
                                size: 15,
                                color: last.state == ChatListItemLastMessageState.read ? c.primary : c.subtle,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Flexible(
                              child:
                                  (previewIcon == null
                                  ? Text.new
                                  : (String t, {TextStyle? style, int? maxLines, TextOverflow? overflow}) => IconText(
                                      previewIcon!,
                                      t,
                                      trailing: iconAfter,
                                      style: style,
                                      maxLines: maxLines,
                                      overflow: overflow,
                                    ))(
                                    preview,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: VibraType.note.copyWith(
                                      color: unread ? c.ink : c.muted,
                                      fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      if (chat.soulmateLetters case final n? when n < 8) SoulSegments(key: Key('soul-bar-${chat.id}'), letters: n),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (last != null)
                        Text(
                          chatTime(L10nScope.of(context), last.createdAt, DateTime.now(), clock: (t) => clockTime(context, t)),
                          style: VibraType.caption.copyWith(
                            color: unread ? c.primary : c.muted,
                            fontWeight: unread ? FontWeight.w800 : null,
                          ),
                        ),
                      if (unread)
                        Container(
                          key: Key('chat-unread-${chat.id}'),
                          margin: const EdgeInsets.only(top: 6),
                          constraints: const BoxConstraints(minWidth: 20),
                          height: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          // Muted: the count stays, in a quiet grey.
                          decoration: BoxDecoration(
                            gradient: muted ? null : AppColors.gradient,
                            color: muted ? c.subtle : null,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${chat.unreadCount}',
                            style: VibraType.micro.copyWith(color: c.onPrimary, fontWeight: FontWeight.w800),
                          ),
                        ),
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
