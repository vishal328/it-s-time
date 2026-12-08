// S-05 data: the notifications list (by chip, cursor paged), the bell's unread count, and marking
// read. Loaded when S19 or a screen with the bell opens, and when the app comes back to the front;
// never polled.
import '../../core/offline/offline_page_cache.dart';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/auth/session.dart';
import '../../core/providers.dart';
import '../../core/realtime/realtime_manager.dart';

/// The bell badge.
class UnreadNotifications extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    // Back in front: count again (pushes may have arrived).
    ref.listen(appForegroundProvider, (was, now) {
      if (now && was == false) ref.invalidateSelf();
    });
    try {
      return (await ref.read(apiProvider).notifications.getUnreadNotifications()).data!.unread;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  void set(int n) => state = AsyncData(n);
}

final unreadNotificationsProvider = AsyncNotifierProvider<UnreadNotifications, int>(UnreadNotifications.new, retry: retryOnlyTransient);

class NotificationsState {
  const NotificationsState({this.items = const [], this.nextCursor, this.loadingMore = false});
  final List<AppNotification> items;
  final String? nextCursor;
  final bool loadingMore;
}

/// S19's list for one chip (null: All).
class NotificationsController extends AsyncNotifier<NotificationsState> {
  NotificationsController(this.category);
  final GetNotificationsCategory? category;

  Future<AppNotificationPage> _page(String? cursor) async {
    try {
      return (await ref.read(apiProvider).notifications.getNotifications(category: category, cursor: cursor)).data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  @override
  Future<NotificationsState> build() async {
    final r = await fetchOrCached(
      ref,
      'notifications.${category?.value ?? 'all'}',
      fetch: () => _page(null),
      toJson: (p) => p.toJson(),
      fromJson: AppNotificationPage.fromJson,
      onBack: ref.invalidateSelf,
    );
    return NotificationsState(items: r.value.items, nextCursor: r.fromCache ? null : r.value.nextCursor);
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || s.nextCursor == null || s.loadingMore) return;
    state = AsyncData(NotificationsState(items: s.items, nextCursor: s.nextCursor, loadingMore: true));
    try {
      final p = await _page(s.nextCursor);
      state = AsyncData(NotificationsState(items: [...s.items, ...p.items], nextCursor: p.nextCursor));
    } on ApiException catch (_) {
      state = AsyncData(NotificationsState(items: s.items, nextCursor: s.nextCursor));
    }
  }

  /// Marks [ids] read (all when null): shown at once in every loaded chip's list (All, Follows...),
  /// the bell follows the server.
  Future<void> markRead([List<String>? ids]) async {
    _showRead(ids);
    for (final cat in <GetNotificationsCategory?>[null, ...GetNotificationsCategory.values]) {
      if (cat != category && ref.read(notificationsProvider(cat).exists)) ref.read(notificationsProvider(cat).notifier)._showRead(ids);
    }
    try {
      final res = await ref.read(apiProvider).notifications.readNotifications(body: ReadNotificationsBody(ids: ids));
      ref.read(unreadNotificationsProvider.notifier).set(res.data!.unread);
    } on DioException catch (_) {
      // Next time.
    }
  }

  void _showRead(List<String>? ids) {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(
      NotificationsState(
        items: [for (final n in s.items) (ids == null || ids.contains(n.id)) ? _read(n) : n],
        nextCursor: s.nextCursor,
        loadingMore: s.loadingMore,
      ),
    );
  }

  static AppNotification _read(AppNotification n) => AppNotification(
    id: n.id,
    type: n.type,
    category: n.category,
    actor: n.actor,
    count: n.count,
    title: n.title,
    body: n.body,
    campaignId: n.campaignId,
    route: n.route,
    createdAt: n.createdAt,
    read: true,
  );
}

final notificationsProvider = AsyncNotifierProvider.autoDispose
    .family<NotificationsController, NotificationsState, GetNotificationsCategory?>(NotificationsController.new, retry: retryOnlyTransient);
