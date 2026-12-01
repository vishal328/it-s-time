// S13 · Conversation (prototype `conversation`): a white header (back, avatar with the online dot,
// name, "Online" or "Last seen recently", ⋯), the "Be kind" and "You both like" rows, bubbles with
// the time and ticks (clock while it waits to send, ✓ sent, ✓✓ delivered, bold ✓✓ read), the request
// note, and the composer. Older messages load on scroll. ⋯: Pin, Mute (8 hours, 1 week, always),
// Delete chat; Report and Block come with S-01. Photos (C-05), gifts (phase 2) and the SOULMATE bar
// (E-09) come with their tickets.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../../tags/data/tag_catalog_repository.dart';
import '../data/chats_controller.dart';
import '../data/conversation_controller.dart';
import '../data/outbox.dart';

String chatRoute(String chatId) => '/chats/$chatId';

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({super.key, required this.chatId});
  final String chatId;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final _text = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      final has = _text.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _text.text;
    if (t.trim().isEmpty) return;
    _text.clear();
    await ref.read(conversationProvider(widget.chatId).notifier).send(t);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Read only while the app is in front.
    ref.listen(appForegroundProvider, (_, v) => ref.read(conversationProvider(widget.chatId).notifier).setVisible(v));
    final async = ref.watch(conversationProvider(widget.chatId));
    final s = async.value;
    final d = s?.detail;
    final me = ref.watch(sessionProvider).user?.id ?? '';

    Widget body;
    if (s == null) {
      body = Center(
        child: async.hasError
            ? Text(context.t('conversation.loadError'), style: VibraType.body.copyWith(color: c.muted))
            : const VibraLoader(),
      );
    } else {
      final bubbles = s.bubbles;
      final iAsked = d != null && d.status == ChatDetailStatus.request && d.startedBy == me && bubbles.any((b) => b.mine);
      final tags = _commonTags(ref, d);
      body = NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 400) ref.read(conversationProvider(widget.chatId).notifier).loadOlder();
          return false;
        },
        // Short chats start at the top (the prototype's column); long ones stay on the newest message.
        child: Align(
          alignment: Alignment.topCenter,
          child: ListView(
            key: const Key('conversation-list'),
            reverse: true,
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            children: [
              if (iAsked) _Sys(context.t('conversation.requestSent'), key: const Key('request-sent')),
              for (final b in bubbles) _BubbleView(bubble: b, chatId: widget.chatId),
              if (s.loadingOlder)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: VibraLoader()),
                ),
              if (s.reachedStart || s.olderCursor == null) ...[
                if (tags.isNotEmpty)
                  _Sys(
                    context.t('conversation.bothLike', {'tags': tags.join(', ')}),
                    key: const Key('both-like'),
                    background: AppColors.sysCommonBg,
                    color: AppColors.sysCommonText,
                  ),
                _Sys(context.t('conversation.beKind')),
              ],
            ],
          ),
        ),
      );
    }

    final canSend = d?.canSend ?? true;
    final name = d?.other.displayName ?? '';
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(detail: d, chatId: widget.chatId),
            Expanded(child: body),
            // .composer
            Container(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + MediaQuery.paddingOf(context).bottom),
              decoration: BoxDecoration(
                color: c.card,
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  // .ib: send a photo (active chats only; requests carry one text).
                  if (d?.status == ChatDetailStatus.active) ...[
                    Semantics(
                      button: true,
                      label: context.t('conversation.addPhoto'),
                      child: GestureDetector(
                        key: const Key('add-photo'),
                        onTap: () => ref.read(conversationProvider(widget.chatId).notifier).sendPhoto(),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(14)),
                          alignment: Alignment.center,
                          child: VIcon(VIcons.image, size: 21, color: c.muted),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(15)),
                      alignment: Alignment.centerLeft,
                      child: TextField(
                        key: const Key('composer'),
                        controller: _text,
                        enabled: canSend,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: VibraType.body.copyWith(color: c.ink),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: canSend
                              ? context.t('conversation.placeholder', {'name': name})
                              : context.t(d?.waitingFor == ChatDetailWaitingFor.closed ? 'conversation.closed' : 'conversation.waiting'),
                          hintStyle: VibraType.body.copyWith(color: c.subtle),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: context.t('conversation.send'),
                    child: GestureDetector(
                      key: const Key('send'),
                      onTap: canSend && _hasText ? _send : null,
                      child: Opacity(
                        opacity: canSend && _hasText ? 1 : .5,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(14)),
                          alignment: Alignment.center,
                          child: VIcon(VIcons.send, size: 19, color: c.onPrimary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Up to 3 shared tag names (the tag catalog has them in the app's language).
  static List<String> _commonTags(WidgetRef ref, ChatDetail? d) {
    if (d == null || d.commonTagIds.isEmpty) return const [];
    final catalog = ref.watch(tagCatalogProvider).value;
    if (catalog == null) return const [];
    final byId = {
      for (final cat in catalog.categories)
        for (final t in cat.tags) t.id: t.label,
    };
    return [for (final id in d.commonTagIds) ?byId[id]].take(3).toList();
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.detail, required this.chatId});
  final ChatDetail? detail;
  final String chatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final d = detail;
    final online = d != null && ref.watch(isOnlineProvider(d.other.id));
    Widget roundButton(VIconData icon, String label, VoidCallback onTap, Key key) => Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        key: key,
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: c.bg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: VIcon(icon, size: icon == VIcons.more ? 20 : 22, color: c.ink),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      decoration: BoxDecoration(
        color: c.card,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          roundButton(
            VIcons.back,
            MaterialLocalizations.of(context).backButtonTooltip,
            () => context.canPop() ? context.pop() : context.go('/'),
            const Key('conversation-back'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              key: const Key('conversation-person'),
              behavior: HitTestBehavior.opaque,
              onTap: d == null ? null : () => context.push('/users/${d.other.id}?via=chat'),
              child: Row(
                children: [
                  if (d != null) VibraAvatar(AvatarConfig.fromJson(d.other.avatar.toJson()), size: 42, online: online),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d?.other.displayName ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: VibraType.bodyStrong.copyWith(color: c.ink),
                        ),
                        if (d != null)
                          Text(
                            context.t(online ? 'conversation.online' : 'conversation.lastSeen'),
                            style: VibraType.caption.copyWith(color: online ? AppColors.onlineText : c.muted, fontWeight: FontWeight.w700),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (d != null)
            roundButton(VIcons.more, context.t('conversation.more'), () => _more(context, ref, d), const Key('conversation-more')),
        ],
      ),
    );
  }

  Future<void> _more(BuildContext context, WidgetRef ref, ChatDetail d) async {
    final n = ref.read(conversationProvider(chatId).notifier);
    final error = context.t('conversation.error');
    Future<void> run(Future<void> Function() action, String? done) async {
      try {
        await action();
        if (done != null && context.mounted) VibraToast.show(context, done);
      } on ApiException catch (_) {
        if (context.mounted) VibraToast.show(context, error);
      }
    }

    final choice = await showVibraSheet<String>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VibraSheetOption(
            key: const Key('more-pin'),
            label: sheet.t(d.pinned ? 'conversation.unpin' : 'conversation.pin'),
            onTap: () => Navigator.pop(sheet, 'pin'),
          ),
          VibraSheetOption(key: const Key('more-mute'), label: sheet.t('conversation.mute'), onTap: () => Navigator.pop(sheet, 'mute')),
          VibraSheetOption(
            key: const Key('more-delete'),
            label: sheet.t('conversation.delete'),
            danger: true,
            onTap: () => Navigator.pop(sheet, 'delete'),
          ),
        ],
      ),
    );
    if (!context.mounted || choice == null) return;
    switch (choice) {
      case 'pin':
        await run(() => n.patch(ChatPatch(pinned: !d.pinned)), context.t(d.pinned ? 'conversation.unpinned' : 'conversation.pinned'));
        unawaited(ref.read(chatListProvider.notifier).refresh().catchError((Object _) {}));
      case 'mute':
        final mute = await showVibraSheet<ChatPatchMute>(
          context,
          title: context.t('conversation.mute'),
          builder: (sheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (m, key) in [
                (ChatPatchMute.field8h, 'conversation.mute8h'),
                (ChatPatchMute.field1w, 'conversation.mute1w'),
                (ChatPatchMute.always, 'conversation.muteAlways'),
                if (d.mutedUntil != null) (ChatPatchMute.off, 'conversation.unmute'),
              ])
                VibraSheetOption(key: Key('mute-${m.value}'), label: sheet.t(key), onTap: () => Navigator.pop(sheet, m)),
            ],
          ),
        );
        if (mute == null || !context.mounted) return;
        await run(
          () => n.patch(ChatPatch(mute: mute)),
          context.t(mute == ChatPatchMute.off ? 'conversation.unmuted' : 'conversation.muted'),
        );
      case 'delete':
        final done = context.t('conversation.deleted');
        try {
          await n.patch(const ChatPatch(deleted: true));
        } on ApiException catch (_) {
          if (context.mounted) VibraToast.show(context, error);
          return;
        }
        unawaited(ref.read(chatListProvider.notifier).refresh().catchError((Object _) {}));
        if (!context.mounted) return;
        context.canPop() ? context.pop() : context.go('/');
        VibraToast.show(context, done);
    }
  }
}

/// .sys: a centred note (12/700 on lavender).
class _Sys extends StatelessWidget {
  const _Sys(this.text, {super.key, this.background, this.color});
  final String text;
  final Color? background, color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: background ?? c.lav2, borderRadius: BorderRadius.circular(10)),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: VibraType.caption.copyWith(color: color ?? AppColors.sysText, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _BubbleView extends ConsumerWidget {
  const _BubbleView({required this.bubble, required this.chatId});
  final Bubble bubble;
  final String chatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final b = bubble;
    final t = b.createdAt.toLocal();
    final time = '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
    final fg = b.mine ? c.onPrimary : c.ink;
    final meta = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          time,
          style: VibraType.badge.copyWith(color: fg.withValues(alpha: .65), fontWeight: FontWeight.w600),
        ),
        if (b.mine) ...[
          const SizedBox(width: 4),
          switch (b.state) {
            BubbleState.pending => VIcon(VIcons.clock, key: Key('pending-${b.key}'), size: 11, color: fg.withValues(alpha: .65)),
            BubbleState.failed => VIcon(VIcons.alert, size: 12, color: fg),
            BubbleState.sent => Text(
              '✓',
              key: Key('sent-${b.key}'),
              style: VibraType.badge.copyWith(color: fg.withValues(alpha: .65)),
            ),
            BubbleState.delivered => Text(
              '✓✓',
              key: Key('delivered-${b.key}'),
              style: VibraType.badge.copyWith(color: fg.withValues(alpha: .65)),
            ),
            BubbleState.read => Text(
              '✓✓',
              key: Key('read-${b.key}'),
              style: VibraType.badge.copyWith(color: fg, fontWeight: FontWeight.w900),
            ),
            null => const SizedBox.shrink(),
          },
        ],
      ],
    );
    final photo = b.kind == ChatMessageKind.image;
    final bubble_ = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .75),
      margin: const EdgeInsets.symmetric(vertical: 3),
      // A photo sits in a 4 px frame (.bubble.me with padding:4px).
      padding: photo ? const EdgeInsets.all(4) : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: b.mine ? AppColors.gradient : null,
        color: b.mine ? null : c.card,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(b.mine ? 18 : 6),
          topRight: Radius.circular(b.mine ? 6 : 18),
          bottomLeft: const Radius.circular(18),
          bottomRight: const Radius.circular(18),
        ),
        boxShadow: b.mine
            ? null
            : [
                BoxShadow(
                  color: c.shadow.withValues(alpha: c.shadow.a * 1.2),
                  blurRadius: 6,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (photo)
            GestureDetector(
              key: Key('photo-${b.key}'),
              onTap: () => showPhoto(context, b),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _Photo(bubble: b, width: 180),
              ),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text(b.text ?? '', style: VibraType.body.copyWith(color: fg)),
            ),
          SizedBox(height: photo ? 4 : 2),
          Padding(padding: photo ? const EdgeInsets.only(right: 8, bottom: 4) : EdgeInsets.zero, child: meta),
        ],
      ),
    );
    return Align(
      key: Key('bubble-${b.key}'),
      alignment: b.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: b.state != BubbleState.failed
          ? bubble_
          : GestureDetector(
              key: Key('failed-${b.key}'),
              onTap: () => _failed(context, ref),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  bubble_,
                  Text(
                    context.t(switch (b.failedCode) {
                      'BLOCKED_WORDS' ||
                      'LINKS_NOT_ALLOWED' ||
                      'REQUEST_PENDING' ||
                      'IMAGE_REJECTED' ||
                      'PHOTOS_AFTER_ACCEPT' => 'conversation.failed.${b.failedCode}',
                      _ => 'conversation.notSent',
                    }),
                    style: VibraType.caption.copyWith(color: c.danger, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _failed(BuildContext context, WidgetRef ref) async {
    final choice = await showVibraSheet<String>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VibraSheetOption(
            key: const Key('failed-retry'),
            label: sheet.t('conversation.retry'),
            onTap: () => Navigator.pop(sheet, 'retry'),
          ),
          VibraSheetOption(
            key: const Key('failed-delete'),
            label: sheet.t('conversation.deleteMessage'),
            danger: true,
            onTap: () => Navigator.pop(sheet, 'delete'),
          ),
        ],
      ),
    );
    final outbox = ref.read(outboxProvider);
    if (choice == 'retry') await outbox.retry(bubble.key);
    if (choice == 'delete') await outbox.discard(bubble.key);
  }
}

/// Starts (or opens) a chat with [userId] and goes to it; says why when it can't.
Future<void> openChatWith(BuildContext context, WidgetRef ref, String userId) async {
  final error = context.t('conversation.error');
  try {
    final r = (await ref.read(apiProvider).chats.startChat(body: StartChatBody(userId: userId))).data!;
    if (!context.mounted) return;
    if (r.outcome == StartChatResultOutcome.refused || r.chat == null) {
      VibraToast.show(context, context.t('conversation.refused.${r.reason?.value ?? 'UNAVAILABLE'}'));
      return;
    }
    await context.push(chatRoute(r.chat!.id));
  } on Object catch (_) {
    if (context.mounted) VibraToast.show(context, error);
  }
}

/// A small "👋 Hi" button (.follow-btn) that opens the chat (S06 rows, S07).
class HiButton extends ConsumerStatefulWidget {
  const HiButton({super.key, required this.userId});
  final String userId;

  @override
  ConsumerState<HiButton> createState() => _HiButtonState();
}

class _HiButtonState extends ConsumerState<HiButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: Key('hi-${widget.userId}'),
        onTap: _busy
            ? null
            : () async {
                setState(() => _busy = true);
                await openChatWith(context, ref, widget.userId);
                if (mounted) setState(() => _busy = false);
              },
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.lav2, borderRadius: BorderRadius.circular(10)),
          child: _busy
              ? const SizedBox(width: 24, child: VibraLoader(size: 18))
              : Text(
                  context.t('discover.hi'),
                  style: VibraType.bodySmall.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                ),
        ),
      ),
    );
  }
}

/// A photo from the outbox file or the signed URL; a quiet placeholder when it can't load.
class _Photo extends StatelessWidget {
  const _Photo({required this.bubble, this.width, this.fit = BoxFit.cover});
  final Bubble bubble;
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget broken() => Container(
      width: width ?? 180,
      height: width ?? 180,
      color: c.cardAlt,
      alignment: Alignment.center,
      child: VIcon(VIcons.image, size: 28, color: c.subtle),
    );
    final path = bubble.localPath;
    if (path != null) return Image.file(File(path), width: width, fit: fit, errorBuilder: (_, _, _) => broken());
    final url = bubble.imageUrl;
    if (url == null) return broken();
    return Image.network(url, width: width, fit: fit, errorBuilder: (_, _, _) => broken());
  }
}

/// Full screen, black, pinch to zoom; a close button (tap to view, C-05).
Future<void> showPhoto(BuildContext context, Bubble b) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (ctx) => Scaffold(
      key: const Key('photo-viewer'),
      backgroundColor: AppColors.photoViewerBg,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 4,
                child: Center(
                  child: _Photo(bubble: b, fit: BoxFit.contain),
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                key: const Key('photo-close'),
                tooltip: ctx.t('conversation.closePhoto'),
                onPressed: () => Navigator.of(ctx).pop(),
                icon: VIcon(VIcons.close, size: 24, color: ctx.colors.onPrimary),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
