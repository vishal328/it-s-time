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
import '../../profile/data/me_controller.dart';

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

/// E-05: posts with #[tag].
class HashtagSource extends PostSource {
  const HashtagSource(this.tag);
  final String tag;
  @override
  bool operator ==(Object other) => other is HashtagSource && other.tag == tag;
  @override
  int get hashCode => tag.hashCode;
}

/// E-05: your saved posts.
class SavedSource extends PostSource {
  const SavedSource();
  @override
  bool operator ==(Object other) => other is SavedSource;
  @override
  int get hashCode => 0;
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
  Set<String> build() {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    return const {};
  }

  void add(Iterable<Post> posts) {
    final more = {for (final p in posts) ...p.hashtags};
    if (!state.containsAll(more)) state = {...state, ...more};
  }
}

final seenHashtagsProvider = NotifierProvider<SeenHashtags, Set<String>>(SeenHashtags.new);

/// Every post list opened this session (feeds, profiles, hashtags, Saved): a post deleted, hidden or
/// published reaches each one that is loaded, not only the feeds.
final postSourcesProvider = Provider<Set<PostSource>>((ref) {
  ref.watch(sessionProvider.select((s) => s.user?.id));
  return <PostSource>{};
});

class PostListController extends AsyncNotifier<PostListState> {
  PostListController(this.source);
  final PostSource source;

  AppDatabase get _db => ref.read(databaseProvider);
  String get _owner => ref.read(sessionProvider).user?.id ?? '';

  /// Only the feeds keep their first page in Drift.
  String? get _cacheKey => switch (source) {
    FeedSource(:final tab) => 'feed.${tab.name}.$_owner',
    UserPostsSource() || HashtagSource() || SavedSource() => null,
  };

  @override
  Future<PostListState> build() async {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    ref.watch(sessionProvider.select((s) => s.user?.id));
    ref.read(postSourcesProvider).add(source);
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
        HashtagSource(:final tag) => await api.posts.getHashtagPosts(tag: tag, cursor: cursor),
        SavedSource() => await api.posts.getSavedPosts(cursor: cursor),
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

  /// Every list loaded now (a hashtag page too), with the feeds and your posts.
  Iterable<PostSource> get _lists => {
    for (final t in FeedTab.values) FeedSource(t),
    if (ref.read(sessionProvider).user?.id case final me?) UserPostsSource(me),
    const SavedSource(),
    ...ref.read(postSourcesProvider),
  };

  /// E-05: Hide or Not interested: the post leaves every list now and never comes back.
  Future<void> hide(String postId, {required bool notInterested}) async {
    try {
      await ref
          .read(apiProvider)
          .posts
          .hidePost(
            id: postId,
            body: HidePostBody(reason: notInterested ? HidePostBodyReason.notInterested : HidePostBodyReason.hidden),
          );
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    for (final s in _lists) {
      if (ref.read(postListProvider(s).exists)) await ref.read(postListProvider(s).notifier).drop(postId);
    }
  }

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
      // Your post shows in the feeds, My posts and the open pages of its hashtags.
      for (final s in _lists) {
        final shows = switch (s) {
          FeedSource() => true,
          UserPostsSource(:final userId) => userId == post.author.id,
          HashtagSource(:final tag) => post.hashtags.contains(tag),
          SavedSource() => false,
        };
        if (shows && ref.read(postListProvider(s).exists)) {
          unawaited(ref.read(postListProvider(s).notifier).refresh().catchError((Object _) {}));
        }
      }
      // Your Posts count on S14.
      unawaited(ref.read(meProvider.notifier).sync());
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
    unawaited(ref.read(meProvider.notifier).sync());
  }
}

/// E-06: the challenges running now (pinned on Explore); refreshed with the feed.
final challengesProvider = FutureProvider<List<ActiveChallengesItemsItem>>((ref) async {
  ref.watch(sessionProvider.select((s) => s.user?.id));
  try {
    return (await ref.read(apiProvider).challenges.getChallenges()).data!.items;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}, retry: retryOnlyTransient);

/// The hashtags most people posted with lately (the server decides the window); refreshed with the feed.
final trendingHashtagsProvider = FutureProvider<List<HashtagCount>>((ref) async {
  ref.watch(sessionProvider.select((s) => s.user?.id));
  try {
    return (await ref.read(apiProvider).posts.getTrendingHashtags()).data!.items;
  } on DioException catch (e) {
    throw ApiException.from(e);
  }
}, retry: retryOnlyTransient);

final postActionsProvider = Provider<PostActions>(PostActions.new);

/// E-05: the latest copy of each post you liked or saved this session (shown at once; the server's
/// answer replaces it). Cards read a post here first, so every list agrees.
class PostOverrides extends Notifier<Map<String, Post>> {
  final _busy = <String>{};

  @override
  Map<String, Post> build() {
    // Scoped to the signed-in person: another account on this phone starts from its own data.
    ref.watch(currentUserIdProvider);
    ref.watch(sessionProvider.select((s) => s.user?.id));
    return const {};
  }

  void _put(Post p) => state = {...state, p.id: p};

  static Post _with(Post p, {bool? liked, int? likeCount, bool? saved, int? saveCount, int? commentCount}) => Post(
    id: p.id,
    author: p.author,
    text: p.text,
    media: p.media,
    audience: p.audience,
    hashtags: p.hashtags,
    createdAt: p.createdAt,
    mine: p.mine,
    likeCount: likeCount ?? p.likeCount,
    commentCount: commentCount ?? p.commentCount,
    saveCount: saveCount ?? p.saveCount,
    liked: liked ?? p.liked,
    saved: saved ?? p.saved,
  );

  /// Likes or unlikes [p] at once; taps while a request is on its way are ignored.
  Future<void> like(Post p) => _toggle(p, like: true);

  /// Saves or unsaves [p] at once.
  Future<void> save(Post p) => _toggle(p, like: false);

  Future<void> _toggle(Post shown, {required bool like}) async {
    final key = '${like ? 'l' : 's'}${shown.id}';
    if (!_busy.add(key)) return;
    final on = like ? !shown.liked : !shown.saved;
    _put(
      like
          ? _with(shown, liked: on, likeCount: shown.likeCount + (on ? 1 : -1))
          : _with(shown, saved: on, saveCount: shown.saveCount + (on ? 1 : -1)),
    );
    try {
      final api = ref.read(apiProvider).posts;
      final res = like
          ? (on ? await api.likePost(id: shown.id) : await api.unlikePost(id: shown.id))
          : (on ? await api.savePost(id: shown.id) : await api.unsavePost(id: shown.id));
      _put(res.data!);
      if (!like && ref.read(postListProvider(const SavedSource()).exists)) {
        unawaited(ref.read(postListProvider(const SavedSource()).notifier).refresh().catchError((Object _) {}));
      }
    } on DioException catch (e) {
      _put(shown);
      throw ApiException.from(e);
    } finally {
      _busy.remove(key);
    }
  }

  /// A comment was added or removed: the count on every card follows.
  void comments(Post p, int count) => _put(_with(p, commentCount: count));
}

final postOverridesProvider = NotifierProvider<PostOverrides, Map<String, Post>>(PostOverrides.new);

/// E-05: S10's comments, oldest first, paged; each with its first replies.
class CommentsState {
  const CommentsState({this.items = const [], this.nextCursor, this.loadingMore = false, this.moreReplies = const {}});
  final List<PostComment> items;
  final String? nextCursor;
  final bool loadingMore;

  /// Replies loaded with "View more replies", by comment.
  final Map<String, List<PostCommentReply>> moreReplies;
}

class CommentsController extends AsyncNotifier<CommentsState> {
  CommentsController(this.postId);
  final String postId;

  PostsClient get _api => ref.read(apiProvider).posts;

  @override
  Future<CommentsState> build() async {
    try {
      final p = (await _api.getPostComments(id: postId)).data!;
      return CommentsState(items: p.items, nextCursor: p.nextCursor);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || s.nextCursor == null || s.loadingMore) return;
    state = AsyncData(CommentsState(items: s.items, nextCursor: s.nextCursor, loadingMore: true, moreReplies: s.moreReplies));
    try {
      final p = (await _api.getPostComments(id: postId, cursor: s.nextCursor)).data!;
      state = AsyncData(CommentsState(items: [...s.items, ...p.items], nextCursor: p.nextCursor, moreReplies: s.moreReplies));
    } on DioException catch (_) {
      state = AsyncData(CommentsState(items: s.items, nextCursor: s.nextCursor, moreReplies: s.moreReplies));
    }
  }

  /// All replies of [commentId].
  Future<void> loadReplies(String commentId) async {
    final s = state.value;
    if (s == null) return;
    try {
      final all = <PostCommentReply>[];
      String? cursor;
      do {
        final p = (await _api.getCommentReplies(id: commentId, cursor: cursor)).data!;
        all.addAll(p.items);
        cursor = p.nextCursor;
      } while (cursor != null);
      state = AsyncData(CommentsState(items: s.items, nextCursor: s.nextCursor, moreReplies: {...s.moreReplies, commentId: all}));
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Adds a comment, or a reply to [parentId]; [post] is the post shown (its count goes up).
  Future<void> add(String text, {String? parentId, Post? post}) async {
    try {
      await _api.commentOnPost(
        id: postId,
        body: PostCommentBody(text: text, parentId: parentId),
      );
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    if (post != null) ref.read(postOverridesProvider.notifier).comments(post, post.commentCount + 1);
    ref.invalidateSelf();
    await future;
  }

  /// Deletes a comment (and its replies, which leave the count too).
  Future<void> delete(String commentId, {Post? post, int replies = 0}) async {
    try {
      await _api.deleteComment(id: commentId);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
    if (post != null) {
      final n = post.commentCount - 1 - replies;
      ref.read(postOverridesProvider.notifier).comments(post, n < 0 ? 0 : n);
    }
    ref.invalidateSelf();
    await future;
  }
}

final commentsProvider = AsyncNotifierProvider.autoDispose.family<CommentsController, CommentsState, String>(
  CommentsController.new,
  retry: retryOnlyTransient,
);
