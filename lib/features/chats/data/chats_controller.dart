// S11 and S12 data (C-03): the chat list and the message requests, kept in Drift so both open at
// once (offline too), refreshed when the screen opens and when the server says a message arrived
// (message.new) or was read. The server decides everything; the app shows it.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/db/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/realtime/realtime_manager.dart';

const chatPageSize = 30;
const _liveDelay = Duration(milliseconds: 300);

class ChatListState {
  const ChatListState({this.items = const [], this.nextCursor, this.loadingMore = false, this.fromCache = false, this.moreError = false});
  final List<ChatListItem> items;
  final String? nextCursor;
  final bool loadingMore;

  /// The next page failed (offline): the list shows Try again instead of loading on its own.
  final bool moreError;

  /// Shown from the cache; the server's answer has not arrived (offline, or still loading).
  final bool fromCache;
  bool get hasMore => nextCursor != null;

  /// Chats with something unread (the Chat tab counts these).
  int get unreadChats => items.where((c) => c.unreadCount > 0).length;
}

CachedChatsCompanion _row(String owner, ChatListItem c) => CachedChatsCompanion.insert(
  owner: owner,
  id: c.id,
  json: jsonEncode(c.toJson()),
  pinned: c.pinned,
  sortAt: c.lastMessage?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
  unread: c.unreadCount,
);

/// Runs [refresh] shortly after a burst of live events (one request for several messages).
mixin _LiveRefresh {
  Timer? _live;

  void listenLive(Ref ref, Future<void> Function() refresh) {
    final sub = ref.read(realtimeEventsProvider).stream.listen((e) {
      // soulmate.letter: the row's letters and the Soulmates chip change.
      // message.unsent: the row's preview may have been the message taken back.
      if (!const {'message.new', 'message.read', 'message.unsent', 'chat.closed', 'soulmate.letter'}.contains(e.name)) return;
      _live?.cancel();
      _live = Timer(_liveDelay, () => unawaited(refresh().catchError((Object _) {})));
    });
    ref.onDispose(() {
      _live?.cancel();
      sub.cancel();
    });
  }
}

class ChatListController extends AsyncNotifier<ChatListState> with _LiveRefresh {
  AppDatabase get _db => ref.read(databaseProvider);
  String get _owner => ref.read(sessionProvider).user?.id ?? '';

  @override
  Future<ChatListState> build() async {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    ref.watch(sessionProvider.select((s) => s.user?.id));
    listenLive(ref, refresh);
    final cached = await _db.readChats(_owner);
    if (cached.isNotEmpty) {
      unawaited(Future.microtask(() => refresh().catchError((Object _) {})));
      final items = [for (final r in cached) ?_parseChat(r.json)];
      return ChatListState(items: items, fromCache: true);
    }
    return _first();
  }

  Future<ChatListPage> _page(String? cursor) async {
    try {
      final res = await ref.read(apiProvider).chats.getChats(filter: GetChatsFilter.all, cursor: cursor, limit: chatPageSize);
      return res.data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<ChatListState> _first() async {
    final p = await _page(null);
    await _db.replaceChats(_owner, [for (final c in p.items) _row(_owner, c)]);
    return ChatListState(items: p.items, nextCursor: p.nextCursor);
  }

  /// The first page again (pull to refresh, a live event). Chats from pages already loaded below it stay
  /// (with their cursor), so a new message never collapses a long list back to its first page. Keeps the
  /// cache on failure.
  Future<void> refresh() async {
    final p = await _page(null);
    final before = state.value;
    final fresh = {for (final c in p.items) c.id};
    // More than the first page was loaded: everything loaded that is not in the new first page follows it
    // (also a chat a new message pushed off the first page), in the order it had.
    final tail = before == null || before.items.length <= p.items.length || p.nextCursor == null
        ? const <ChatListItem>[]
        : [
            for (final c in before.items)
              if (!fresh.contains(c.id)) c,
          ];
    final items = [...p.items, ...tail];
    await _db.replaceChats(_owner, [for (final c in items) _row(_owner, c)]);
    if (!ref.mounted) return;
    state = AsyncData(ChatListState(items: items, nextCursor: tail.isEmpty ? p.nextCursor : before!.nextCursor));
  }

  /// Pin, mute or delete [chatId] from the list (long press). Delete leaves the list at once.
  Future<void> patch(String chatId, ChatPatch patch) async {
    if (patch.deleted == true) await _remove(chatId);
    // Pin and mute show at once; the server's list follows (and puts it back on failure).
    if (patch.pinned != null || patch.mute != null) {
      await _update(chatId, (j) {
        if (patch.pinned != null) j['pinned'] = patch.pinned;
        if (patch.mute case final m?) j['mutedUntil'] = mutedUntilFor(m, DateTime.now())?.toUtc().toIso8601String();
      });
    }
    try {
      await ref.read(apiProvider).chats.updateChat(id: chatId, body: patch);
    } on DioException catch (e) {
      // Not deleted after all: the server's list brings it back.
      unawaited(refresh().catchError((Object _) {}));
      throw ApiException.from(e);
    }
    unawaited(refresh().catchError((Object _) {}));
  }

  /// Marks everything in [chatId] read without opening it.
  Future<void> markRead(String chatId) async {
    try {
      await ref.read(apiProvider).chats.readChat(id: chatId, body: const ReadChatBody());
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    await markReadLocally(chatId);
  }

  Future<void> _update(String chatId, void Function(Map<String, dynamic> json) change) async {
    final s = state.value;
    if (s == null) return;
    final i = s.items.indexWhere((c) => c.id == chatId);
    if (i < 0) return;
    final json = s.items[i].toJson();
    change(json);
    final next = ChatListItem.fromJson(json);
    final items = [...s.items]..[i] = next;
    state = AsyncData(ChatListState(items: items, nextCursor: s.nextCursor, loadingMore: s.loadingMore, fromCache: s.fromCache));
    await _db.upsertChats([_row(_owner, next)]);
  }

  Future<void> _remove(String chatId) async {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(
      ChatListState(
        items: [
          for (final c in s.items)
            if (c.id != chatId) c,
        ],
        nextCursor: s.nextCursor,
        fromCache: s.fromCache,
      ),
    );
    await _db.deleteChat(_owner, chatId);
  }

  /// You read [chatId]: its unread count (and the Chat tab badge) clears at once, also when the
  /// socket's message.read did not arrive.
  Future<void> markReadLocally(String chatId) async {
    final s = state.value;
    if (s == null) return;
    final i = s.items.indexWhere((c) => c.id == chatId);
    if (i < 0 || s.items[i].unreadCount == 0) return;
    final json = s.items[i].toJson()..['unreadCount'] = 0;
    final read = ChatListItem.fromJson(json);
    final items = [...s.items]..[i] = read;
    state = AsyncData(ChatListState(items: items, nextCursor: s.nextCursor, loadingMore: s.loadingMore, fromCache: s.fromCache));
    await _db.upsertChats([_row(_owner, read)]);
  }

  /// Try again after a failed page.
  Future<void> retryMore() async {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(ChatListState(items: s.items, nextCursor: s.nextCursor, fromCache: s.fromCache));
    await loadMore();
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore || s.moreError) return;
    state = AsyncData(ChatListState(items: s.items, nextCursor: s.nextCursor, loadingMore: true, fromCache: s.fromCache));
    try {
      final p = await _page(s.nextCursor);
      await _db.upsertChats([for (final c in p.items) _row(_owner, c)]);
      final seen = s.items.map((c) => c.id).toSet();
      state = AsyncData(ChatListState(items: [...s.items, ...p.items.where((c) => !seen.contains(c.id))], nextCursor: p.nextCursor));
    } on ApiException catch (_) {
      state = AsyncData(ChatListState(items: s.items, nextCursor: s.nextCursor, fromCache: s.fromCache, moreError: true));
    }
  }
}

typedef ChatListPage = ChatList;

/// A cached row; null when saved by an older app version (the server's answer replaces it).
ChatListItem? _parseChat(String json) {
  try {
    final map = (jsonDecode(json) as Map).cast<String, Object?>()
      // R-04: rows saved before streaks still open offline (no streak until the server answers).
      ..putIfAbsent('streak', () => null);
    // AN-01: streaks saved before the countdown have no end time.
    if (map['streak'] case final Map<Object?, Object?> streak) map['streak'] = {...streak, 'endsAt': streak['endsAt']};
    return ChatListItem.fromJson(map);
  } on Object catch (_) {
    return null;
  }
}

final chatListProvider = AsyncNotifierProvider<ChatListController, ChatListState>(ChatListController.new, retry: retryOnlyTransient);

/// Server-side search over names and message text (not cached).
final chatSearchProvider = FutureProvider.autoDispose.family<List<ChatListItem>, String>((ref, q) async {
  try {
    final res = await ref.read(apiProvider).chats.getChats(filter: GetChatsFilter.all, q: q, limit: chatPageSize);
    return res.data!.items;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}, retry: retryOnlyTransient);

/// Message requests to you (S12), cached so the banner and the screen show at once.
class RequestsController extends AsyncNotifier<List<ChatRequest>> with _LiveRefresh {
  AppDatabase get _db => ref.read(databaseProvider);
  String get _key => 'requests.${ref.read(sessionProvider).user?.id ?? ''}';

  @override
  Future<List<ChatRequest>> build() async {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    ref.watch(sessionProvider.select((s) => s.user?.id));
    listenLive(ref, refresh);
    final raw = await _db.readSetting(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final cached = [for (final j in jsonDecode(raw) as List) ChatRequest.fromJson((j as Map).cast<String, Object?>())];
        unawaited(Future.microtask(() => refresh().catchError((Object _) {})));
        return cached;
      } on Object catch (_) {
        // A copy from an older version: load from the API.
      }
    }
    return _fetch();
  }

  Future<List<ChatRequest>> _fetch() async {
    try {
      final items = (await ref.read(apiProvider).chats.getChatRequests(limit: 50)).data!.items;
      await _save(items);
      return items;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> _save(List<ChatRequest> items) => _db.writeSetting(_key, jsonEncode([for (final r in items) r.toJson()]));

  Future<void> refresh() async {
    final items = await _fetch();
    if (ref.mounted) state = AsyncData(items);
  }

  Future<void> _answer(String id, Future<void> Function() call) async {
    final before = state.value ?? const <ChatRequest>[];
    final after = before.where((r) => r.id != id).toList();
    state = AsyncData(after);
    try {
      await call();
      await _save(after);
    } on DioException catch (e) {
      state = AsyncData(before);
      throw ApiException.from(e);
    }
  }

  /// Accepts: the chat moves to the list.
  Future<void> accept(String id) async {
    await _answer(id, () => ref.read(apiProvider).chats.acceptChatRequest(id: id));
    unawaited(ref.read(chatListProvider.notifier).refresh().catchError((Object _) {}));
  }

  /// Declines quietly (the sender isn't told).
  Future<void> decline(String id) => _answer(id, () => ref.read(apiProvider).chats.declineChatRequest(id: id));
}

final requestsProvider = AsyncNotifierProvider<RequestsController, List<ChatRequest>>(RequestsController.new, retry: retryOnlyTransient);

/// The Chat tab badge: chats with unread messages plus requests.
final chatBadgeProvider = Provider<int>((ref) {
  final chats = ref.watch(chatListProvider).value?.unreadChats ?? 0;
  final requests = ref.watch(requestsProvider).value?.length ?? 0;
  return chats + requests;
});

/// When a chat muted with [m] at [now] is muted until (the server's rule): null for off, far ahead for always.
DateTime? mutedUntilFor(ChatPatchMute m, DateTime now) => switch (m) {
  ChatPatchMute.off => null,
  ChatPatchMute.field8h => now.add(const Duration(hours: 8)),
  ChatPatchMute.field1w => now.add(const Duration(days: 7)),
  ChatPatchMute.always => DateTime.utc(9999, 12, 31),
};

/// A chat muted until [mutedUntil] is muted right now.
bool isMuted(DateTime? mutedUntil) => mutedUntil != null && mutedUntil.isAfter(DateTime.now());
