// S12 · Message requests (prototype `requests`): "They won't know you've seen it until you accept.",
// then a card per request (avatar with the online dot, flag, name and age, their first message in
// quotes) with Accept (then the chat opens), Decline and Block (S-01).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/realtime/realtime_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/empty_state.dart';
import '../../../core/ui/vibra_scroll_list.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_card.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/chats_controller.dart';
import 'conversation_screen.dart';
import '../../../core/ui/ui_state.dart';
import '../../safety/safety.dart';
import '../../../core/ui/verified_badge.dart';

class RequestsScreen extends ConsumerWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(requestsProvider);
    final items = async.value;
    Widget body;
    if (items == null) {
      body = Center(
        child: async.hasError
            ? Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  context.t('requests.loadError'),
                  textAlign: TextAlign.center,
                  style: VibraType.body.copyWith(color: c.muted),
                ),
              )
            : const VibraLoader(),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () => ref.read(requestsProvider.notifier).refresh(),
        child: VibraScrollList(
          bottom: 30,
          empty: items.isEmpty ? const EmptyState('requests-none') : null,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                context.t('requests.note'),
                style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w500),
              ),
            ),
            for (final r in items) _RequestCard(key: ValueKey(r.id), request: r),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VibraSubHeader(title: context.t('requests.title'), onBack: () => context.canPop() ? context.pop() : context.go('/')),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends ConsumerStatefulWidget {
  const _RequestCard({super.key, required this.request});
  final ChatRequest request;

  @override
  ConsumerState<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<_RequestCard> with UiStateMixin {
  bool _busy = false;

  Future<void> _answer(bool accept) async {
    ui.update(() => _busy = true);
    final ok = context.t('requests.accepted');
    final failed = context.t('requests.error');
    try {
      final n = ref.read(requestsProvider.notifier);
      await (accept ? n.accept(widget.request.id) : n.decline(widget.request.id));
      if (accept && mounted) {
        VibraToast.show(context, ok);
        // Accepted: straight into the chat (prototype acceptReq).
        unawaited(context.push(chatRoute(widget.request.id)));
      }
    } on ApiException catch (_) {
      if (mounted) {
        VibraToast.show(context, failed);
        ui.update(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final r = widget.request;
    final online = ref.watch(isOnlineProvider(r.from.id));
    final name = r.from.displayName ?? '';
    final who = r.from.age == null
        ? context.t('requests.personNoAge', {'flag': r.from.flag ?? '', 'name': name})
        : context.t('requests.person', {'flag': r.from.flag ?? '', 'name': name, 'age': '${r.from.age}'});
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: VibraCard(
        key: Key('request-${r.id}'),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                VibraAvatar(AvatarConfig.fromJson(r.from.avatar.toJson()), size: 50, online: online),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(who.trim(), style: VibraType.bodyStrong.copyWith(color: c.ink)),
                          ),
                          if (r.from.verified) ...[const SizedBox(width: 5), const VerifiedBadge(size: 15)],
                        ],
                      ),
                      if (r.message != null)
                        Text(
                          context.t('requests.message', {'text': r.message!}),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: VibraType.note.copyWith(color: c.muted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: VibraButton(
                    key: Key('request-accept-${r.id}'),
                    label: context.t('requests.accept'),
                    variant: VibraButtonVariant.gradient,
                    small: true,
                    loading: _busy,
                    onPressed: _busy ? null : () => _answer(true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: VibraButton(
                    key: Key('request-decline-${r.id}'),
                    label: context.t('requests.decline'),
                    variant: VibraButtonVariant.ghost,
                    small: true,
                    onPressed: _busy ? null : () => _answer(false),
                  ),
                ),
                const SizedBox(width: 8),
                // .btn.white.sm Block (S-01): blocks them and drops the request.
                VibraButton(
                  key: Key('request-block-${r.id}'),
                  label: context.t('block.action'),
                  variant: VibraButtonVariant.white,
                  small: true,
                  expand: false,
                  onPressed: _busy ? null : () => blockUser(context, ref, userId: r.from.id, name: r.from.displayName ?? ''),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
