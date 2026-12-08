// E-01: follow state shared by S07 and S17. A tap shows the new state at once (optimistic); the API
// answer confirms it, and an error puts the old state back. Lists are cursor-paged (one request per
// page, the next page only when the list scrolls near its end).
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/providers.dart';
import '../../home/live_sync.dart';
import '../../profile/data/me_controller.dart';

/// Follow states set in this session ({userId: following}), over what the screens loaded. Cleared
/// when the signed-in user changes.
class FollowOverrides extends Notifier<Map<String, bool>> {
  final Set<String> _busy = {};

  @override
  Map<String, bool> build() {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    _busy.clear();
    return const {};
  }

  void _set(String id, bool v) => state = {...state, id: v};

  /// Follows or unfollows [userId]; [was] is the state shown before the tap. Ignored while a change
  /// for the same person is on its way. Throws [ApiException] after rolling back.
  Future<FollowState?> setFollowing(String userId, {required bool follow, required bool was}) async {
    if (!_busy.add(userId)) return null;
    _set(userId, follow);
    try {
      final api = ref.read(apiProvider).follows;
      final res = follow ? await api.follow(userId: userId) : await api.unfollow(userId: userId);
      final s = res.data!;
      _set(userId, s.isFollowing);
      if (s.isFollowing != was) {
        await ref.read(meProvider.notifier).adjustFollowing(s.isFollowing ? 1 : -1);
        ref.read(liveSyncProvider).afterFollow();
      }
      return s;
    } on DioException catch (e) {
      _set(userId, was);
      throw ApiException.from(e);
    } finally {
      _busy.remove(userId);
    }
  }
}

final followOverridesProvider = NotifierProvider<FollowOverrides, Map<String, bool>>(FollowOverrides.new);

/// Whether you follow [userId]: this session's change, else what the server sent ([loaded]).
bool isFollowingNow(Map<String, bool> overrides, String userId, bool loaded) => overrides[userId] ?? loaded;

/// A follower count that includes your own change since it was loaded.
int followersNow(Map<String, bool> overrides, String userId, {required int loaded, required bool loadedFollowing}) {
  final now = overrides[userId];
  if (now == null || now == loadedFollowing) return loaded;
  return now ? loaded + 1 : (loaded > 0 ? loaded - 1 : 0);
}

enum FollowListKind { followers, following }

typedef FollowListKey = ({String userId, FollowListKind kind});

class FollowListState {
  const FollowListState({this.items = const [], this.nextCursor, this.loadingMore = false, this.moreError = false});
  final List<FollowListItem> items;
  final String? nextCursor;
  final bool loadingMore;

  /// Loading the next page failed (shown as a retry row at the end).
  final bool moreError;
  bool get hasMore => nextCursor != null;

  FollowListState copyWith({
    List<FollowListItem>? items,
    String? nextCursor,
    bool clearCursor = false,
    bool? loadingMore,
    bool? moreError,
  }) => FollowListState(
    items: items ?? this.items,
    nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: moreError ?? this.moreError,
  );
}

const followPageSize = 30;

class FollowListController extends AsyncNotifier<FollowListState> {
  FollowListController(this.key);
  final FollowListKey key;

  Future<FollowPage> _page(String? cursor) async {
    final api = ref.read(apiProvider).follows;
    try {
      final res = key.kind == FollowListKind.followers
          ? await api.getFollowers(id: key.userId, cursor: cursor, limit: followPageSize)
          : await api.getFollowing(id: key.userId, cursor: cursor, limit: followPageSize);
      return res.data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  @override
  Future<FollowListState> build() async {
    final p = await _page(null);
    return FollowListState(items: p.items, nextCursor: p.nextCursor);
  }

  /// The next page; does nothing while one is loading or when there is none.
  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, moreError: false));
    try {
      final p = await _page(s.nextCursor);
      final seen = s.items.map((i) => i.id).toSet();
      state = AsyncData(FollowListState(items: [...s.items, ...p.items.where((i) => !seen.contains(i.id))], nextCursor: p.nextCursor));
    } on ApiException catch (_) {
      state = AsyncData(s.copyWith(loadingMore: false, moreError: true));
    }
  }
}

final followListProvider = AsyncNotifierProvider.autoDispose.family<FollowListController, FollowListState, FollowListKey>(
  FollowListController.new,
  retry: retryOnlyTransient,
);
