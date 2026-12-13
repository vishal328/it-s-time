// E-07: Viewed me and My views, cursor-paged (the next page only when the list nears its end).
// Visits are recorded by the profile API when a profile opens; the app never sends a separate call.
// Loading the first page of Viewed me clears the new-visitor badge on the server, and here at once.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/providers.dart';
import '../../ads/ad_placement.dart';
import '../../ads/ads_controller.dart';
import '../../profile/data/me_controller.dart';

enum VisitsKind { viewedMe, myViews }

class VisitsState {
  const VisitsState({
    this.items = const [],
    this.nextCursor,
    this.loadingMore = false,
    this.moreError = false,
    this.locked = 0,
  });
  final List<VisitItem> items;

  /// Viewed me with ads on: more visitors hidden until a rewarded ad is watched.
  final int locked;
  final String? nextCursor;
  final bool loadingMore;
  final bool moreError;
  bool get hasMore => nextCursor != null;
}

const visitsPageSize = 30;

class VisitsController extends AsyncNotifier<VisitsState> {
  VisitsController(this.kind);
  final VisitsKind kind;

  Future<({List<VisitItem> items, String? nextCursor, int locked})> _page(String? cursor) async {
    final api = ref.read(apiProvider).visitors;
    try {
      if (kind == VisitsKind.viewedMe) {
        final p = (await api.getMyVisitors(cursor: cursor, limit: visitsPageSize)).data!;
        return (items: p.items, nextCursor: p.nextCursor, locked: p.locked ?? 0);
      }
      final p = (await api.getMyViews(cursor: cursor, limit: visitsPageSize)).data!;
      return (items: p.items, nextCursor: p.nextCursor, locked: 0);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  @override
  Future<VisitsState> build() async {
    final p = await _page(null);
    if (kind == VisitsKind.viewedMe) await ref.read(meProvider.notifier).clearNewVisitors();
    // Locked visitors: the rewarded ad gets ready now, before the tap.
    if (p.locked > 0) unawaited(ref.read(adsControllerProvider.notifier).preload(AdPlacement.rewardVisitors));
    return VisitsState(items: p.items, nextCursor: p.nextCursor, locked: p.locked);
  }

  /// Viewed me: watch a rewarded ad, the server shows a few more people, the list reloads. Returns
  /// null when it worked, else why not (noAd, limit).
  Future<String?> unlockMore() async {
    final ads = ref.read(adsControllerProvider.notifier);
    // Not loaded yet (a quick tap): wait a little for it.
    await ads.preload(AdPlacement.rewardVisitors).timeout(const Duration(seconds: 8), onTimeout: () => null);
    final earned = await ads.showRewarded(AdPlacement.rewardVisitors);
    if (!earned) return 'noAd';
    try {
      await ref.read(apiProvider).ads.claimAdReward(body: const AdRewardBody(kind: AdRewardBodyKind.visitors));
    } on DioException catch (e) {
      return ApiException.from(e).code == 'REWARD_LIMIT' ? 'limit' : 'noAd';
    }
    final p = await _page(null);
    state = AsyncData(VisitsState(items: p.items, nextCursor: p.nextCursor, locked: p.locked));
    return null;
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(VisitsState(items: s.items, nextCursor: s.nextCursor, loadingMore: true));
    try {
      final p = await _page(s.nextCursor);
      final seen = s.items.map((i) => i.id).toSet();
      state = AsyncData(
        VisitsState(items: [...s.items, ...p.items.where((i) => !seen.contains(i.id))], nextCursor: p.nextCursor, locked: p.locked),
      );
    } on ApiException catch (_) {
      state = AsyncData(VisitsState(items: s.items, nextCursor: s.nextCursor, moreError: true));
    }
  }
}

final visitsProvider = AsyncNotifierProvider.autoDispose.family<VisitsController, VisitsState, VisitsKind>(
  VisitsController.new,
  retry: retryOnlyTransient,
);
