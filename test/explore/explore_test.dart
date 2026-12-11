// E-04: S08 Explore, S09 Create post and S10 Post against a fake posts server. Done when: a post made
// on phone A shows on phone B in the right tabs, and scrolling 200 posts stays smooth (one request a
// page, photos loaded lazily from a disk cache).
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/media/media_image.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/realtime/realtime_manager.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/ui/vibra_tab_bar.dart';
import 'package:vibra_app/features/explore/data/posts_controller.dart';
import 'package:vibra_app/features/explore/presentation/create_post_screen.dart';
import 'package:vibra_app/features/explore/presentation/post_card.dart';

import '../chats/chat_list_test.dart' show uid;
import '../chats/photos_test.dart' show FakeUploader;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

const _avatar = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};

Map<String, Object?> postJson(
  String id, {
  String text = 'Hello',
  bool mine = false,
  String name = 'Leela',
  bool following = false,
  String audience = 'everyone',
  List<String> photos = const [],
  List<String> hashtags = const [],
  int likes = 0,
  int comments = 0,
  bool liked = false,
  bool saved = false,
}) => {
  'id': id,
  'author': {
    'id': mine ? testUser.id : uid(500),
    'handle': name.toLowerCase(),
    'displayName': name,
    'flag': '🇮🇳',
    'avatar': _avatar,
    'following': following,
  },
  'text': text,
  'media': [
    for (final m in photos) {'id': m, 'url': 'https://r2.test/$m.webp', 'urlExpiresAt': null},
  ],
  'audience': audience,
  'hashtags': hashtags,
  'createdAt': '2026-12-01T09:00:00.000Z',
  'mine': mine,
  'likeCount': likes,
  'commentCount': comments,
  'saveCount': 0,
  'liked': liked,
  'saved': saved,
};

class FakePosts {
  /// Each feed's posts, newest first.
  final feeds = <String, List<Map<String, Object?>>>{'for-you': [], 'following': [], 'latest': []};
  final mine = <Map<String, Object?>>[];
  final calls = <String>[];
  final created = <Map>[];
  bool offline = false;
  String? refuse;
  int pageSize = 20;

  /// E-05: likes and saves by me, hidden posts, comments per post (oldest first), saved list.
  final likes = <String>{};
  final saves = <String>{};
  final hidden = <String, String>{};
  final comments = <String, List<Map<String, Object?>>>{};
  final saved = <Map<String, Object?>>[];
  final tagged = <String, List<Map<String, Object?>>>{};

  /// E-06: challenges running now.
  List<Map<String, Object?>> challenges = [];
  bool failLikes = false;
  int _c = 0;

  Map<String, Object?>? _find(String id) => [...feeds.values.expand((x) => x), ...mine, ...saved].where((x) => x['id'] == id).firstOrNull;

  Map<String, Object?> comment(
    String id,
    String text, {
    String? parentId,
    bool mineToo = false,
    int replyCount = 0,
    List<Object?> replies = const [],
  }) => {
    'id': id,
    'postId': 'a',
    'parentId': parentId,
    'author': {
      'id': mineToo ? testUser.id : uid(600),
      'handle': 'omar',
      'displayName': mineToo ? 'Me' : 'Omar',
      'flag': null,
      'avatar': _avatar,
    },
    'text': text,
    'createdAt': '2026-12-01T09:00:00.000Z',
    'canDelete': mineToo,
    'replyCount': replyCount,
    'replies': replies,
  };

  FakeResponse call(RequestOptions o) {
    if (offline) throw DioException.connectionError(requestOptions: o, reason: 'offline');
    final path = o.path.replaceFirst(RegExp('^.*/api/v1'), '');
    final cursor = o.queryParameters['cursor'];
    calls.add('${o.method} $path${cursor != null ? ' @$cursor' : ''}');
    FakeResponse page(List<Map<String, Object?>> all) {
      final from = cursor == null ? 0 : int.parse('$cursor');
      final items = all.skip(from).take(pageSize).toList();
      final next = from + pageSize < all.length ? '${from + pageSize}' : null;
      return FakeResponse(200, {'items': items, 'nextCursor': next});
    }

    final act = RegExp(r'^/posts/([^/]+)/(like|save|hide|comments)$').firstMatch(path);
    if (act != null) {
      final id = act.group(1)!;
      final p = _find(id);
      if (p == null) return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'x'});
      switch (act.group(2)) {
        case 'like' || 'save':
          if (failLikes) return const FakeResponse(500, {'code': 'INTERNAL', 'message': 'x'});
          final set = act.group(2) == 'like' ? likes : saves;
          final on = o.method == 'PUT';
          on ? set.add(id) : set.remove(id);
          return FakeResponse(200, {
            ...p,
            'liked': likes.contains(id),
            'likeCount': (p['likeCount']! as int) + (likes.contains(id) ? 1 : 0),
            'saved': saves.contains(id),
            'saveCount': saves.contains(id) ? 1 : 0,
          });
        case 'hide':
          final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
          hidden[id] = '${body['reason']}';
          for (final l in feeds.values) {
            l.removeWhere((x) => x['id'] == id);
          }
          return const FakeResponse(204);
        default:
          final list = comments.putIfAbsent(id, () => []);
          if (o.method == 'POST') {
            final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
            final c = comment('c${++_c}', body['text'] as String, parentId: body['parentId'] as String?, mineToo: true);
            if (body['parentId'] != null) {
              final parent = list.firstWhere((x) => x['id'] == body['parentId']);
              parent['replies'] = [...(parent['replies']! as List), c];
              parent['replyCount'] = (parent['replyCount']! as int) + 1;
            } else {
              list.add(c);
            }
            p['commentCount'] = (p['commentCount']! as int) + 1;
            return FakeResponse(201, c);
          }
          return FakeResponse(200, {'items': list, 'nextCursor': null});
      }
    }
    final replies = RegExp(r'^/comments/([^/]+)/replies$').firstMatch(path);
    if (replies != null) {
      return FakeResponse(200, {
        'items': [for (var i = 0; i < 5; i++) comment('r$i', 'reply $i', parentId: replies.group(1))],
        'nextCursor': null,
      });
    }
    final delComment = RegExp(r'^/comments/([^/]+)$').firstMatch(path);
    if (delComment != null && o.method == 'DELETE') {
      for (final l in comments.values) {
        l.removeWhere((x) => x['id'] == delComment.group(1));
      }
      return const FakeResponse(204);
    }
    if (path == '/me/saved') return page(saved);
    if (path == '/challenges') return FakeResponse(200, {'items': challenges});
    final tag = RegExp(r'^/hashtags/([^/]+)/posts$').firstMatch(path);
    if (tag != null) return page(tagged[Uri.decodeComponent(tag.group(1)!)] ?? const []);
    final feed = RegExp(r'^/feed/(for-you|following|latest)$').firstMatch(path);
    if (feed != null) return page(feeds[feed.group(1)]!);
    if (RegExp(r'^/users/[^/]+/posts$').hasMatch(path)) return page(mine);
    if (path == '/posts' && o.method == 'POST') {
      if (refuse != null) return FakeResponse(429, {'code': refuse, 'message': 'no'});
      final body = (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
      created.add(body);
      final p = postJson(
        'new-${created.length}',
        text: body['text'] as String? ?? '',
        mine: true,
        audience: body['audience'] as String,
        photos: [...?(body['mediaIds'] as List?)?.cast<String>()],
      );
      mine.insert(0, p);
      if (body['audience'] == 'everyone') feeds['latest']!.insert(0, p);
      return FakeResponse(201, p);
    }
    final one = RegExp(r'^/posts/([^/]+)$').firstMatch(path);
    if (one != null) {
      final id = one.group(1)!;
      final all = [...feeds.values.expand((x) => x), ...mine];
      final p = all.where((x) => x['id'] == id).firstOrNull;
      if (o.method == 'DELETE') {
        for (final l in [...feeds.values, mine]) {
          l.removeWhere((x) => x['id'] == id);
        }
        return const FakeResponse(204);
      }
      return p == null ? const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'x'}) : FakeResponse(200, p);
    }
    return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': 'x'});
  }
}

/// No disk in widget tests: counts which photos were asked for (real file I/O would hang fake time).
class FakeImageCache extends MediaImageCache {
  FakeImageCache() : super(dir: () async => Directory.systemTemp, download: (_, _) async {});
  final asked = <String>[];

  @override
  Future<File> fileFor(String mediaId, String url) {
    asked.add(mediaId);
    return Future.value(File('/nonexistent/$mediaId.webp'));
  }
}

/// The profile fake, plus follow and unfollow (E-01).
FakeResponse Function(RequestOptions) profileWithFollows(List<String> follows) {
  final profile = FakeProfile();
  return (o) {
    final m = RegExp(r'/follows/([^/]+)$').firstMatch(o.path);
    if (m != null) {
      follows.add('${o.method} ${m.group(1)}');
      return FakeResponse(200, {'isFollowing': o.method == 'POST', 'followsYou': false, 'followers': 1});
    }
    return profile.call(o);
  };
}

Future<dynamic> openExplore(
  WidgetTester tester,
  FakePosts posts, {
  FakeUploader? uploader,
  List<String>? picked,
  List<String>? follows,
  dynamic db,
  FakeImageCache? images,
}) async {
  final app = await pumpVibraApp(
    tester,
    server: profileWithFollows(follows ?? []),
    posts: posts.call,
    db: db,
    overrides: [
      if (uploader != null) mediaUploaderProvider.overrideWithValue(uploader),
      postPhotoPickerProvider.overrideWithValue((max) async => [...?picked].take(max).toList()),
      mediaImageCacheProvider.overrideWithValue(images ?? FakeImageCache()),
    ],
  );
  await settle(tester);
  await tester.tap(find.descendant(of: find.byType(VibraTabBar), matching: find.bySemanticsLabel('Explore')));
  await settle(tester);
  return app;
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  test('hashtags as the server reads them; the text shows them coloured', () {
    expect(hashtagsIn('Run #Morning #morning #नमस्ते and #run_club!'), ['morning', 'नमस्ते', 'run_club']);
    final spans = hashtagSpans('a #b c', const TextStyle());
    expect(spans.map((s) => (s as TextSpan).text), ['a ', '#b', ' c']);
  });

  test('the photo cache downloads each photo once', () async {
    var n = 0;
    final dir = await Directory.systemTemp.createTemp('mic');
    final cache = MediaImageCache(
      dir: () async => dir,
      download: (url, path) async {
        n++;
        await File(path).writeAsBytes([1]);
      },
    );
    final a = await cache.fileFor('m1', 'https://x/m1?sig=1');
    final b = await cache.fileFor('m1', 'https://x/m1?sig=2');
    expect(a.path, b.path);
    expect(n, 1);
  });

  testWidgets('S08: the Explore tab, the three feeds and the empty state', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [
      postJson('a', text: 'Sunset run #running', hashtags: ['running']),
    ];
    posts.feeds['latest'] = [postJson('b', text: 'Latest one')];
    await openExplore(tester, posts);
    expect(find.text('Stories from everywhere'), findsOneWidget);
    expect(find.text('Sunset run #running'), findsOneWidget);
    expect(find.text('Follow'), findsOneWidget);

    await tester.tap(find.text('Latest'));
    await settle(tester);
    expect(find.text('Latest one'), findsOneWidget);
    await tester.tap(find.text('Following'));
    await settle(tester);
    expect(find.byKey(const Key('feed-empty')), findsOneWidget);
    expect(posts.calls.where((c) => c.startsWith('GET /feed/')), ['GET /feed/for-you', 'GET /feed/latest', 'GET /feed/following']);
  });

  testWidgets('200 posts: one request a page as you scroll; photos load once each, lazily', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [
      for (var i = 0; i < 200; i++) postJson('p$i', text: 'post $i', photos: i % 5 == 0 ? ['m$i'] : const []),
    ];
    final images = FakeImageCache();
    await openExplore(tester, posts, images: images);
    // Lazily: only the photos near the top were asked for so far.
    expect(images.asked.length, lessThan(5));
    final list = find.byKey(const Key('explore-list'));
    for (var i = 0; i < 80 && find.text('post 199').evaluate().isEmpty; i++) {
      await tester.drag(list, const Offset(0, -1500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('post 199'), findsOneWidget);
    // Every photo was shown (a card scrolled back in asks again; the disk cache answers it).
    expect(images.asked.toSet().length, 40);
    expect(posts.calls.where((c) => c.startsWith('GET /feed/for-you')).toList(), [
      'GET /feed/for-you',
      for (var p = 20; p < 200; p += 20) 'GET /feed/for-you @$p',
    ]);
  });

  testWidgets('the first page opens from Drift offline', (tester) async {
    final db = memoryDb();
    final posts = FakePosts();
    posts.feeds['for-you'] = [postJson('a', text: 'Cached post')];
    await openExplore(tester, posts, db: db);
    expect(find.text('Cached post'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final offline = FakePosts()..offline = true;
    await openExplore(tester, offline, db: db);
    expect(find.text('Cached post'), findsOneWidget);
  });

  testWidgets('S09: write, pick the audience, add photos and post; it shows in Latest and My posts', (tester) async {
    final posts = FakePosts();
    final uploader = FakeUploader(['img-1', 'img-2']);
    await openExplore(tester, posts, uploader: uploader, picked: ['/tmp/a.jpg', '/tmp/b.jpg']);
    await tapKey(tester, 'composer-card');
    expect(find.text('New post'), findsOneWidget);
    expect(
      tester
          .widget<GestureDetector>(find.descendant(of: find.byKey(const Key('compose-post')), matching: find.byType(GestureDetector)).first)
          .onTap,
      isNull,
    );

    await tester.enterText(find.byKey(const Key('compose-text')), 'Beach day #Goa #sunset');
    await settle(tester);
    expect(find.text('#goa'), findsOneWidget);
    expect(find.text('22/1000'), findsOneWidget);
    await tapKey(tester, 'compose-audience');
    await tapKey(tester, 'audience-followers');
    expect(find.text('Followers'), findsOneWidget);
    await tapKey(tester, 'compose-add-photo');
    expect(find.byKey(const Key('compose-photo-1')), findsOneWidget);
    await tapKey(tester, 'compose-post');
    await settle(tester);
    expect(uploader.uploaded, ['/tmp/a.jpg', '/tmp/b.jpg']);
    expect(posts.created.single, {
      'text': 'Beach day #Goa #sunset',
      'mediaIds': ['img-1', 'img-2'],
      'audience': 'followers',
    });
    expect(find.text('New post'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('S09: refused posts say why and stay open', (tester) async {
    final posts = FakePosts()..refuse = 'POST_LIMIT';
    await openExplore(tester, posts);
    await tapKey(tester, 'composer-card');
    await tester.enterText(find.byKey(const Key('compose-text')), 'one more');
    await settle(tester);
    await tapKey(tester, 'compose-post');
    expect(find.text("You've posted a lot today. Try again tomorrow."), findsOneWidget);
    expect(find.text('New post'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('hashtag suggestions come from tags seen in Explore', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [
      postJson('a', text: '#travel time', hashtags: ['travel']),
    ];
    await openExplore(tester, posts);
    await tapKey(tester, 'composer-card');
    await tapKey(tester, 'compose-add-tags');
    await tapKey(tester, 'suggest-travel');
    expect(tester.widget<TextField>(find.byKey(const Key('compose-text'))).controller!.text, '#travel ');
  });

  testWidgets('Follow on a post; delete your own; S10 shows a post or says it is gone', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [postJson('a', text: 'theirs'), postJson('b', text: 'my own', mine: true)];
    final follows = <String>[];
    final app = await openExplore(tester, posts, follows: follows);
    await tapKey(tester, 'post-follow-${uid(500)}');
    expect(follows, ['POST ${uid(500)}']);
    expect(find.text('Following'), findsWidgets);

    await tapKey(tester, 'post-more-b');
    await tapKey(tester, 'post-delete');
    expect(posts.calls, contains('DELETE /posts/b'));
    expect(find.text('my own'), findsNothing);
    await tester.pump(const Duration(seconds: 3));

    app.container.read(routerProvider).push(postRoute('a'));
    await settle(tester);
    expect(find.text('theirs'), findsWidgets);
    app.container.read(routerProvider).push(postRoute('missing'));
    await settle(tester);
    expect(find.byKey(const Key('post-gone')), findsOneWidget);
  });

  testWidgets('no feed refresh while the app is in the background', (tester) async {
    final posts = FakePosts();
    final app = await openExplore(tester, posts);
    final before = posts.calls.length;
    final feed = app.container.read(postListProvider(const FeedSource(FeedTab.forYou)).notifier);
    app.container.read(appForegroundProvider.notifier).value = false;
    // The refresh writes to Drift: let real async run.
    await tester.runAsync(feed.refresh);
    expect(posts.calls.length, before);
    app.container.read(appForegroundProvider.notifier).value = true;
    await tester.runAsync(feed.refresh);
    expect(posts.calls.length, before + 1);
  });

  testWidgets('My posts on the profile: empty state, then your posts', (tester) async {
    final posts = FakePosts();
    final app = await openExplore(tester, posts);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tester.scrollUntilVisible(find.byKey(const Key('myposts-empty')), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('Share your first post'), findsOneWidget);
  });

  testWidgets('My posts on the profile are full post cards in a list under the tabs; a card opens the post', (tester) async {
    final posts = FakePosts();
    posts.mine.addAll([
      postJson('m1', text: 'First day in Goa', mine: true, photos: ['p1'], likes: 12, comments: 3),
      postJson('m2', text: 'Just words', mine: true),
    ]);
    final app = await openExplore(tester, posts);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    final list = find.byKey(const Key('profile-posts-list'));
    await tester.scrollUntilVisible(list, 300, scrollable: find.byType(Scrollable).last);
    // "Create post" first, then the posts one under another, each a full card with its counts.
    final create = tester.getTopLeft(find.byKey(const Key('my-posts-new')));
    final first = find.byKey(const ValueKey('profile-card-m1'));
    expect(tester.getTopLeft(first).dy, greaterThan(create.dy));
    expect(find.descendant(of: first, matching: find.text('First day in Goa')), findsOneWidget);
    expect(find.descendant(of: first, matching: find.text('12')), findsOneWidget);
    // Every post here is yours: the card starts with the time, not your avatar and "You" again.
    expect(find.descendant(of: first, matching: find.text('You')), findsNothing);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('profile-card-m2')), 300, scrollable: find.byType(Scrollable).last);
    expect(tester.getTopLeft(find.byKey(const ValueKey('profile-card-m2'))).dy, greaterThan(tester.getTopLeft(first).dy));
    await tester.tap(find.text('Just words'));
    await settle(tester);
    // S10 shows the full post card.
    expect(find.byKey(const Key('post-m2')), findsOneWidget);
  });

  testWidgets('a post with several photos shows dots under them; one photo shows none', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [
      postJson('two', text: 'Two', photos: ['a', 'b']),
      postJson('one', text: 'One', photos: ['c']),
    ];
    await openExplore(tester, posts);
    expect(find.byKey(const Key('post-dots-two')), findsOneWidget);
    expect(find.byKey(const Key('post-dots-one')), findsNothing);
  });

  testWidgets('double-tap a photo likes it once with a heart; a tap opens it full screen', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [
      postJson('ph', text: 'Sunset', photos: ['a', 'b']),
    ];
    await openExplore(tester, posts);
    final photo = find.byKey(const Key('post-photo-tap-ph'));
    await tester.tap(photo);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(photo);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('post-like-burst')), findsOneWidget);
    await settle(tester);
    expect(posts.likes, {'ph'});
    // A second double-tap keeps the like (it never unlikes).
    await tester.tap(photo);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(photo);
    await settle(tester);
    expect(posts.likes, {'ph'});

    await tester.tap(photo);
    await settle(tester);
    expect(find.byKey(const Key('post-photo-viewer')), findsOneWidget);
    expect(find.text('1/2'), findsWidgets);
    await tester.tap(find.byKey(const Key('photo-viewer-close')));
    await settle(tester);
    expect(find.byKey(const Key('post-photo-viewer')), findsNothing);
  });

  testWidgets('the create button waits until the composer card scrolls off, and steps aside while reading down', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [for (var i = 0; i < 12; i++) postJson('p$i', text: 'Post $i')];
    await openExplore(tester, posts);
    bool shown() =>
        tester
            .widget<IgnorePointer>(find.ancestor(of: find.byKey(const Key('create-post')), matching: find.byType(IgnorePointer)).first)
            .ignoring ==
        false;
    expect(shown(), isFalse);

    // Reading down: still out of the way.
    await tester.drag(find.byKey(const Key('explore-list')), const Offset(0, -900));
    await settle(tester);
    expect(shown(), isFalse);

    // Scrolling back up a little (the card still off screen): it comes back and opens the composer.
    await tester.drag(find.byKey(const Key('explore-list')), const Offset(0, 200));
    await settle(tester);
    expect(shown(), isTrue);
    await tapKey(tester, 'create-post');
    expect(find.text('New post'), findsOneWidget);
  });
}
