// E-04 data: the three Explore feeds (For You, Following, Latest; the first page of each kept in
// Drift so Explore opens at once, offline too), your own posts (S14 My posts), one post (S10), and
// publishing (S09: photos made WebP and uploaded by F-09, then the post). Feeds refresh when the
// screen opens, on pull and after you post; never while the app is in the background.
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

enum FeedTab { forYou, following, latest }

/// Where a list of posts comes from: a feed tab, or one person's posts.
sealed class PostSource {
  const PostSource();
}

class FeedSource extends PostSource {
  const FeedSource(this.tab);
  final FeedTab tab;
  @override
  bool operator ==(Object other) => other is FeedSource && other.tab == tab;
  @override
  int get hashCode => tab.hashCode;
}

class UserPostsSource extends PostSource {
  const UserPostsSource(this.userId);
  final String userId;
  @override
  bool operator ==(Object other) => other is UserPostsSource && other.userId == userId;
  @override
  int get hashCode => userId.hashCode;
}

class PostListState {
  const PostListState({this.items = const [], this.nextCursor, this.loadingMore = false, this.fromCache = false});
  final List<Post> items;
  final String? nextCursor;
  final bool loadingMore;

  /// Shown from Drift; the server's first page has not arrived yet.
  final bool fromCache;
  bool get hasMore => nextCursor != null;

  PostListState copyWith({List<Post>? items}) =>
      PostListState(items: items ?? this.items, nextCursor: nextCursor, loadingMore: loadingMore, fromCache: fromCache);
}

/// Hashtags seen in loaded posts: S09 suggests them as you type.
class SeenHashtags extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void add(Iterable<Post> posts) {
    final more = {for (final p in posts) ...p.hashtags};
    if (!state.containsAll(more)) state = {...state, ...more};
  }
}

final seenHashtagsProvider = NotifierProvider<SeenHashtags, Set<String>>(SeenHashtags.new);

class PostListController extends AsyncNotifier<PostListState> {
  PostListController(this.source);
  final PostSource source;

  AppDatabase get _db => ref.read(databaseProvider);
  String get _owner => ref.read(sessionProvider).user?.id ?? '';

  /// Only the feeds keep their first page in Drift.
  String? get _cacheKey => switch (source) {
    FeedSource(:final tab) => 'feed.${tab.name}.$_owner',
    UserPostsSource() => null,
  };

  @override
  Future<PostListState> build() async {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    final key = _cacheKey;
    if (key != null) {
      final raw = await _db.readSetting(key);
      if (raw != null && raw.isNotEmpty) {
        try {
          final page = PostPage.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
          ref.read(seenHashtagsProvider.notifier).add(page.items);
          unawaited(Future.microtask(() => refresh().catchError((Object _) {})));
          return PostListState(items: page.items, nextCursor: page.nextCursor, fromCache: true);
        } on Object catch (_) {
          // Saved by an older app version: load from the server.
        }
      }
    }
    return _first();
  }

  Future<PostPage> _page(String? cursor) async {
    try {
      final api = ref.read(apiProvider);
      final res = switch (source) {
        FeedSource(tab: FeedTab.forYou) => await api.feed.getForYouFeed(cursor: cursor),
        FeedSource(tab: FeedTab.following) => await api.feed.getFollowingFeed(cursor: cursor),
        FeedSource(tab: FeedTab.latest) => await api.feed.getLatestFeed(cursor: cursor),
        UserPostsSource(:final userId) => await api.posts.getUserPosts(id: userId, cursor: cursor),
      };
      ref.read(seenHashtagsProvider.notifier).add(res.data!.items);
      return res.data!;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<PostListState> _first() async {
    final p = await _page(null);
    final key = _cacheKey;
    if (key != null) await _db.writeSetting(key, jsonEncode(p.toJson()));
    return PostListState(items: p.items, nextCursor: p.nextCursor);
  }

  /// The first page again (pull to refresh, after posting). Skipped while the app is in the
  /// background; keeps what is shown when offline.
  Future<void> refresh() async {
    if (!ref.read(appForegroundProvider)) return;
    final fresh = await _first();
    if (ref.mounted) state = AsyncData(fresh);
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(PostListState(items: s.items, nextCursor: s.nextCursor, loadingMore: true));
    try {
      final p = await _page(s.nextCursor);
      final seen = s.items.map((x) => x.id).toSet();
      state = AsyncData(PostListState(items: [...s.items, ...p.items.where((x) => !seen.contains(x.id))], nextCursor: p.nextCursor));
    } on ApiException catch (_) {
      state = AsyncData(PostListState(items: s.items, nextCursor: s.nextCursor));
    }
  }

  /// A post was deleted: it leaves this list (and the cached first page).
  Future<void> drop(String postId) async {
    final s = state.value;
    if (s == null || !s.items.any((p) => p.id == postId)) return;
    final items = s.items.where((p) => p.id != postId).toList();
    state = AsyncData(s.copyWith(items: items));
    final key = _cacheKey;
    if (key != null) await _db.writeSetting(key, jsonEncode(PostPage(items: items, nextCursor: s.nextCursor).toJson()));
  }
}

final postListProvider = AsyncNotifierProvider.family<PostListController, PostListState, PostSource>(
  PostListController.new,
  retry: retryOnlyTransient,
);

/// One post (S10), from a loaded list when it is there, else the server.
final postProvider = FutureProvider.autoDispose.family<Post, String>((ref, id) async {
  try {
    return (await ref.read(apiProvider).posts.getPost(id: id)).data!;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}, retry: retryOnlyTransient);

class PostActions {
  PostActions(this.ref);
  final Ref ref;

  Iterable<PostSource> get _lists => [
    for (final t in FeedTab.values) FeedSource(t),
    if (ref.read(sessionProvider).user?.id case final me?) UserPostsSource(me),
  ];

  /// S09: uploads the photos at [paths] (WebP, F-09), then posts. Throws [ApiException] or
  /// [MediaUploadException].
  Future<Post> publish({required String text, required List<String> paths, required PostAudience audience}) async {
    final uploader = ref.read(mediaUploaderProvider);
    final ids = <String>[];
    for (final path in paths) {
      ids.add((await uploader.uploadFile(path)).id);
    }
    try {
      final post =
          (await ref
                  .read(apiProvider)
                  .posts
                  .createPost(
                    body: CreatePostBody(
                      text: text.trim().isEmpty ? null : text,
                      mediaIds: ids.isEmpty ? null : ids,
                      audience: CreatePostBodyAudience.fromJson(audience.value),
                    ),
                  ))
              .data!;
      // Your post shows in Latest and My posts; the others pick it up on their next refresh.
      for (final s in _lists) {
        if (ref.read(postListProvider(s).exists)) unawaited(ref.read(postListProvider(s).notifier).refresh().catchError((Object _) {}));
      }
      return post;
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Deletes your post everywhere it is shown.
  Future<void> delete(String postId) async {
    try {
      await ref.read(apiProvider).posts.deletePost(id: postId);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    for (final s in _lists) {
      if (ref.read(postListProvider(s).exists)) await ref.read(postListProvider(s).notifier).drop(postId);
    }
  }
}

final postActionsProvider = Provider<PostActions>(PostActions.new);
