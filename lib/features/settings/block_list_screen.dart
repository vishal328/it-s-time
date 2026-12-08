// S28 · Block list (prototype `blocklist`): the people you blocked (avatar, name, Unblock), paged, or
// the blocked-none empty state.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/empty_state.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_scroll_list.dart';
import '../../core/ui/vibra_sub_header.dart';
import '../../core/ui/vibra_toast.dart';
import '../avatar/vibra_avatar.dart';
import '../home/live_sync.dart';

const blockListRoute = '/settings/blocked';

class BlockListState {
  const BlockListState(this.items, this.nextCursor);
  final List<BlockedPerson> items;
  final String? nextCursor;
}

class BlockListController extends AsyncNotifier<BlockListState> {
  @override
  Future<BlockListState> build() async {
    try {
      final page = (await ref.read(apiProvider).blocks.listBlocks(limit: 30)).data!;
      return BlockListState(page.items, page.nextCursor);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s?.nextCursor == null) return;
    try {
      final page = (await ref.read(apiProvider).blocks.listBlocks(cursor: s!.nextCursor, limit: 30)).data!;
      state = AsyncData(BlockListState([...s.items, ...page.items], page.nextCursor));
    } on DioException catch (_) {
      // Next scroll.
    }
  }

  /// Unblocks [id]; the row goes at once and comes back if the server says no.
  Future<void> unblock(String id) async {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(BlockListState(s.items.where((x) => x.id != id).toList(), s.nextCursor));
    try {
      await ref.read(apiProvider).blocks.unblockUser(userId: id);
    } on DioException catch (e) {
      state = AsyncData(s);
      throw ApiException.from(e);
    }
    // They can show again in Discover, feeds and chats.
    ref.read(liveSyncProvider).afterBlock();
  }
}

final blockListProvider = AsyncNotifierProvider.autoDispose<BlockListController, BlockListState>(
  BlockListController.new,
  retry: retryOnlyTransient,
);

class BlockListScreen extends ConsumerWidget {
  const BlockListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(blockListProvider);
    final s = async.value;
    Widget body;
    if (s == null) {
      body = Center(
        child: async.hasError
            ? Text(context.t('blockList.loadError'), style: VibraType.body.copyWith(color: c.muted))
            : const VibraLoader(),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () => ref.refresh(blockListProvider.future),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 400) ref.read(blockListProvider.notifier).loadMore();
            return false;
          },
          child: VibraScrollList(
            bottom: 30,
            empty: s.items.isEmpty ? const EmptyState('blocked-none', key: Key('blocked-empty')) : null,
            children: [
              if (s.items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: VibraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, p) in s.items.indexed) ...[
                          if (i > 0) Divider(height: 1, thickness: 1, color: c.rowDivider),
                          Padding(
                            key: ValueKey('blocked-${p.id}'),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: 46),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    [if (p.flag != null) p.flag!, p.displayName ?? p.handle ?? ''].join(' '),
                                    style: VibraType.bodyStrong.copyWith(color: c.ink),
                                  ),
                                ),
                                VibraButton(
                                  key: Key('unblock-${p.id}'),
                                  label: context.t('blockList.unblock'),
                                  variant: VibraButtonVariant.ghost,
                                  small: true,
                                  expand: false,
                                  onPressed: () async {
                                    try {
                                      await ref.read(blockListProvider.notifier).unblock(p.id);
                                      if (context.mounted) VibraToast.show(context, context.t('blockList.unblocked'));
                                    } on ApiException catch (_) {
                                      if (context.mounted) VibraToast.show(context, context.t('blockList.error'));
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            VibraSubHeader(title: context.t('blockList.title'), onBack: () => Navigator.of(context).pop()),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
