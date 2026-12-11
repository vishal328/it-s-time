// S11: long press on a chat in the list. The person on top, then Pin or Unpin, Mute or Unmute, Mark as
// read (when something is unread), Report, Block and Delete chat (asked first). The server applies
// each one; the list updates at once and refreshes.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/sound/vibra_sound.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../../safety/safety.dart';
import '../data/chats_controller.dart';

Future<void> showChatActions(BuildContext context, WidgetRef ref, ChatListItem chat) async {
  Feel.tick();
  final name = chat.other.displayName ?? '';
  final muted = isMuted(chat.mutedUntil);
  final choice = await showVibraSheet<String>(
    context,
    builder: (sheet) {
      final c = sheet.colors;
      return Column(
        key: const Key('chat-actions'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Row(
              children: [
                VibraAvatar(AvatarConfig.fromJson(chat.other.avatar.toJson()), size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VibraType.bodyStrong.copyWith(color: c.ink),
                  ),
                ),
              ],
            ),
          ),
          VibraSheetOption(
            key: const Key('chat-action-pin'),
            label: sheet.t(chat.pinned ? 'conversation.unpin' : 'conversation.pin'),
            onTap: () => Navigator.pop(sheet, 'pin'),
          ),
          VibraSheetOption(
            key: const Key('chat-action-mute'),
            label: sheet.t(muted ? 'conversation.unmute' : 'conversation.mute'),
            onTap: () => Navigator.pop(sheet, muted ? 'unmute' : 'mute'),
          ),
          if (chat.unreadCount > 0)
            VibraSheetOption(
              key: const Key('chat-action-read'),
              label: sheet.t('chats.markRead'),
              onTap: () => Navigator.pop(sheet, 'read'),
            ),
          VibraSheetOption(
            key: const Key('chat-action-report'),
            label: sheet.t('report.action'),
            onTap: () => Navigator.pop(sheet, 'report'),
          ),
          VibraSheetOption(
            key: const Key('chat-action-block'),
            label: sheet.t('block.action'),
            danger: true,
            onTap: () => Navigator.pop(sheet, 'block'),
          ),
          VibraSheetOption(
            key: const Key('chat-action-delete'),
            label: sheet.t('conversation.delete'),
            danger: true,
            onTap: () => Navigator.pop(sheet, 'delete'),
          ),
        ],
      );
    },
  );
  if (choice == null || !context.mounted) return;
  final list = ref.read(chatListProvider.notifier);
  final error = context.t('conversation.error');

  Future<void> run(Future<void> Function() action, String? done, {VIconData? icon}) async {
    try {
      await action();
      if (done != null && context.mounted) VibraToast.show(context, done, icon: icon);
    } on ApiException catch (_) {
      if (context.mounted) VibraToast.show(context, error);
    }
  }

  switch (choice) {
    case 'pin':
      await run(
        () => list.patch(chat.id, ChatPatch(pinned: !chat.pinned)),
        context.t(chat.pinned ? 'conversation.unpinned' : 'conversation.pinned'),
      );
    case 'unmute':
      await run(() => list.patch(chat.id, const ChatPatch(mute: ChatPatchMute.off)), context.t('conversation.unmuted'));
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
            ])
              VibraSheetOption(key: Key('chat-mute-${m.value}'), label: sheet.t(key), onTap: () => Navigator.pop(sheet, m)),
          ],
        ),
      );
      if (mute == null || !context.mounted) return;
      await run(() => list.patch(chat.id, ChatPatch(mute: mute)), context.t('conversation.muted'), icon: VIcons.bellOff);
    case 'read':
      await run(() => list.markRead(chat.id), null);
    case 'report':
      await showReportSheet(
        context,
        ref,
        title: context.t('report.title', {'name': name}),
        targetType: ReportBodyTargetType.chat,
        targetId: chat.id,
      );
    case 'block':
      if (await blockUser(context, ref, userId: chat.other.id, name: name)) {
        await list.refresh().catchError((Object _) {});
      }
    case 'delete':
      final sure = await showVibraSheet<bool>(
        context,
        title: context.t('chats.deleteTitle'),
        builder: (sheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
              child: Text(sheet.t('chats.deleteBody', {'name': name}), style: VibraType.body.copyWith(color: sheet.colors.muted)),
            ),
            VibraSheetOption(
              key: const Key('chat-delete-confirm'),
              label: sheet.t('conversation.delete'),
              danger: true,
              onTap: () => Navigator.pop(sheet, true),
            ),
            VibraSheetOption(
              key: const Key('chat-delete-cancel'),
              label: sheet.t('common.cancel'),
              onTap: () => Navigator.pop(sheet, false),
            ),
          ],
        ),
      );
      if (sure != true || !context.mounted) return;
      await run(() => list.patch(chat.id, const ChatPatch(deleted: true)), context.t('conversation.deleted'));
  }
}
