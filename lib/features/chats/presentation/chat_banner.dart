// A new message while the app is open: the server sends no push then (you are connected), so a small
// banner slides down over the screen you are on: their avatar, name and the first line. Tap opens the
// chat; swipe it up or wait and it goes. Not shown inside that chat, on the chat list (it updates
// there), or for a chat you muted.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/router/router.dart';
import '../../../core/sound/vibra_sound.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/icon_text.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../avatar/vibra_avatar.dart';
import '../../home/live_sync.dart';
import '../data/chats_controller.dart';
import 'conversation_screen.dart';

/// What one banner shows.
class ChatBannerData {
  const ChatBannerData({required this.chat, required this.kind, this.text});
  final ChatListItem chat;

  /// The message's kind (text, image, voice).
  final String kind;
  final String? text;
}

class ChatBanner {
  ChatBanner(this.ref);
  final Ref ref;

  /// How long a banner stays.
  static const duration = Duration(seconds: 4);

  StreamSubscription<RealtimeEvent>? _sub;
  OverlayEntry? _entry;
  Timer? _timer;

  /// Where the app is now (tests replace it): the route's path and the Home tab shown.
  @visibleForTesting
  ({String path, HomeSection? section}) Function()? where;

  void start() {
    _sub = ref.read(realtimeEventsProvider).stream.listen((e) => unawaited(_on(e).catchError((Object _) {})));
  }

  ({String path, HomeSection? section}) _where() =>
      where?.call() ??
      (
        // The top screen (a pushed chat counts; the configuration's uri stays the base location).
        path: _top(), section: ref.read(liveSyncProvider).section,
      );

  String _top() {
    final c = ref.read(routerProvider).routerDelegate.currentConfiguration;
    return c.isEmpty ? '' : Uri.parse(c.last.matchedLocation).path;
  }

  /// False where the message shows by itself: inside that chat, or on the chat list.
  bool _wanted(String chatId) {
    final w = _where();
    if (w.path == chatRoute(chatId)) return false;
    if (w.path == '/' && w.section == HomeSection.chat) return false;
    return true;
  }

  Future<void> _on(RealtimeEvent e) async {
    if (e.name != 'message.new') return;
    final chatId = e.data['chatId'];
    final senderId = e.data['senderId'];
    final kind = e.data['kind'];
    if (chatId is! String || senderId is! String || kind is! String) return;
    if (senderId == ref.read(sessionProvider).user?.id) return;
    if (!const {'text', 'image', 'voice'}.contains(kind)) return;
    if (!_wanted(chatId)) return;
    // Who sent it, and whether you muted them, come from the chat list (a new chat: fetched first).
    ChatListItem? find() => ref.read(chatListProvider).value?.items.where((c) => c.id == chatId).firstOrNull;
    await ref.read(chatListProvider.future);
    var chat = find();
    if (chat == null) {
      await ref.read(chatListProvider.notifier).refresh();
      chat = find();
    }
    if (chat == null || isMuted(chat.mutedUntil) || !_wanted(chatId)) return;
    show(ChatBannerData(chat: chat, kind: kind, text: e.data['text'] as String?));
  }

  void show(ChatBannerData data) {
    final router = ref.read(routerProvider);
    // The navigator's own overlay (its context sits above it, so Overlay.of would find none).
    final overlay = router.routerDelegate.navigatorKey.currentState?.overlay;
    if (overlay == null) return;
    hide();
    Feel.receive();
    _entry = OverlayEntry(
      builder: (_) => ChatBannerView(
        data: data,
        onTap: () {
          hide();
          unawaited(router.push(chatRoute(data.chat.id)));
        },
        onDismiss: hide,
      ),
    );
    overlay.insert(_entry!);
    _timer = Timer(duration, hide);
  }

  void hide() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }

  void dispose() {
    hide();
    unawaited(_sub?.cancel());
  }
}

final chatBannerProvider = Provider<ChatBanner>((ref) {
  final banner = ChatBanner(ref)..start();
  ref.onDispose(banner.dispose);
  return banner;
});

class ChatBannerView extends StatelessWidget {
  const ChatBannerView({super.key, required this.data, required this.onTap, required this.onDismiss});
  final ChatBannerData data;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final chat = data.chat;
    final name = chat.other.displayName ?? '';
    final request = chat.status == ChatListItemStatus.request;
    final (VIconData? icon, String line) = request
        ? (null, context.t('chats.bannerRequest'))
        : switch (data.kind) {
            'image' => (VIcons.camera, context.t('chats.photo')),
            'voice' => (VIcons.mic, context.t('chats.voice')),
            _ => (null, (data.text ?? '').replaceAll('\n', ' ')),
          };
    final lineStyle = VibraType.note.copyWith(color: c.muted, fontWeight: FontWeight.w500);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 12,
      right: 12,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (_, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, -24 * (1 - t)), child: child),
        ),
        // The root overlay has no Material above it (text style, ink).
        child: Material(
          type: MaterialType.transparency,
          child: Dismissible(
            key: ValueKey('chat-banner-${chat.id}'),
            direction: DismissDirection.up,
            onDismissed: (_) => onDismiss(),
            child: Semantics(
              liveRegion: true,
              button: true,
              label: context.t('chats.bannerOpen', {'name': name}),
              child: GestureDetector(
                key: const Key('chat-banner'),
                onTap: onTap,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.line),
                    boxShadow: const [AppColors.bannerShadow],
                  ),
                  child: Row(
                    children: [
                      VibraAvatar(AvatarConfig.fromJson(chat.other.avatar.toJson()), size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: VibraType.button.copyWith(color: c.ink),
                            ),
                            const SizedBox(height: 2),
                            if (icon == null)
                              Text(line, key: const Key('chat-banner-line'), maxLines: 1, overflow: TextOverflow.ellipsis, style: lineStyle)
                            else
                              IconText(
                                icon,
                                line,
                                key: const Key('chat-banner-line'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: lineStyle,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
