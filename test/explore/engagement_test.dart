// E-05 in the app: optimistic like and save (double taps send one request; a failure rolls back),
// Hide and Not interested (the post leaves the feed for good), S10 comments with replies and delete,
// and the Saved and hashtag screens.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/explore/presentation/post_card.dart';

import '../helpers.dart';
import '../profile/profile_test.dart' show tapKey;
import 'explore_test.dart';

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

  testWidgets('like: shown at once, a double tap sends one request; unlike; a failure rolls back', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [postJson('a', text: 'like me', likes: 4)];
    await openExplore(tester, posts);
    expect(find.descendant(of: find.byKey(const Key('post-like-a')), matching: find.text('4')), findsOneWidget);
    await tester.tap(find.byKey(const Key('post-like-a')));
    await tester.tap(find.byKey(const Key('post-like-a')));
    await tester.pump();
    expect(find.descendant(of: find.byKey(const Key('post-like-a')), matching: find.text('5')), findsOneWidget);
    await settle(tester);
    expect(posts.calls.where((c) => c.endsWith('/like')), ['PUT /posts/a/like']);
    expect(find.descendant(of: find.byKey(const Key('post-like-a')), matching: find.text('5')), findsOneWidget);

    await tapKey(tester, 'post-like-a');
    expect(posts.calls.where((c) => c.endsWith('/like')).last, 'DELETE /posts/a/like');
    expect(find.descendant(of: find.byKey(const Key('post-like-a')), matching: find.text('4')), findsOneWidget);

    posts.failLikes = true;
    await tapKey(tester, 'post-like-a');
    expect(find.descendant(of: find.byKey(const Key('post-like-a')), matching: find.text('4')), findsOneWidget);
    expect(find.text("Couldn't do that. Try again."), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('save from the card and the ⋯ menu; Saved lists it', (tester) async {
    final posts = FakePosts();
    final p = postJson('a', text: 'keep me');
    posts.feeds['for-you'] = [p];
    final app = await openExplore(tester, posts);
    await tapKey(tester, 'post-save-a');
    expect(posts.saves, {'a'});
    expect(find.textContaining('Saved'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tapKey(tester, 'post-more-a');
    expect(find.text('Remove from saved'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    posts.saved.add({...p, 'saved': true});
    app.container.read(routerProvider).push('/saved');
    await settle(tester);
    expect(find.text('keep me'), findsOneWidget);
  });

  testWidgets('Hide and Not interested: the post leaves the feed and does not come back', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [postJson('a', text: 'hide me'), postJson('b', text: 'meh'), postJson('c', text: 'keep')];
    await openExplore(tester, posts);
    await tapKey(tester, 'post-more-a');
    await tapKey(tester, 'post-hide');
    expect(find.text('hide me'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tapKey(tester, 'post-more-b');
    await tapKey(tester, 'post-not-interested');
    expect(find.text('meh'), findsNothing);
    expect(posts.hidden, {'a': 'hidden', 'b': 'not_interested'});
    await tester.pump(const Duration(seconds: 3));

    // Pull to refresh: still gone (the server leaves them out).
    await tester.drag(find.byKey(const Key('explore-list')), const Offset(0, 400));
    await settle(tester);
    expect(find.text('keep'), findsOneWidget);
    expect(find.text('hide me'), findsNothing);
  });

  testWidgets('S10: comments with replies, more replies, comment, reply and delete yours', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [postJson('a', text: 'talk', comments: 3)];
    posts.comments['a'] = [
      posts.comment('k1', 'nice!', replyCount: 6, replies: [posts.comment('k2', 'agreed', parentId: 'k1')]),
    ];
    final app = await openExplore(tester, posts);
    app.container.read(routerProvider).push(postRoute('a'));
    await settle(tester);
    expect(find.text('Comments · 3'), findsOneWidget);
    expect(find.text('nice!'), findsOneWidget);
    expect(find.text('agreed'), findsOneWidget);
    expect(find.byKey(const Key('delete-k1')), findsNothing); // not mine, not my post

    await tapKey(tester, 'more-replies-k1');
    expect(find.text('reply 4'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('comment-input')), 'my thought');
    await tapKey(tester, 'comment-send');
    expect(find.text('my thought'), findsOneWidget);
    expect(find.text('Comments · 4'), findsOneWidget);

    await tapKey(tester, 'reply-k1');
    expect(find.text('Replying to Omar'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('comment-input')), 'a reply');
    await tapKey(tester, 'comment-send');
    expect(posts.comments['a']!.first['replyCount'], 7);
    expect(find.byKey(const Key('replying-to')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('delete-c1')));
    await tapKey(tester, 'delete-c1');
    await tapKey(tester, 'comment-delete-confirm');
    expect(posts.calls, contains('DELETE /comments/c1'));
    expect(find.text('my thought'), findsNothing);
  });

  testWidgets('E-06: a running challenge is pinned on Explore and opens its hashtag; none, nothing shows', (tester) async {
    final posts = FakePosts();
    posts.challenges = [
      {
        'id': '11111111-1111-4111-8111-111111111111',
        'tag': 'ididittoday',
        'banner': 'Share what you did today!',
        'endsAt': '2026-12-09T00:00:00.000Z',
        'pinned': true,
      },
      {
        'id': '22222222-2222-4222-8222-222222222222',
        'tag': 'thisweekswish',
        'banner': 'Your wish',
        'endsAt': '2026-12-09T00:00:00.000Z',
        'pinned': false,
      },
    ];
    posts.tagged['ididittoday'] = [postJson('t1', text: 'I ran 5 km #ididittoday')];
    await openExplore(tester, posts);
    expect(find.text('Share what you did today!'), findsOneWidget);
    expect(find.byKey(const Key('challenge-chip-thisweekswish')), findsOneWidget);
    await tapKey(tester, 'challenge-banner-ididittoday');
    expect(find.text('I ran 5 km #ididittoday'), findsOneWidget);
  });

  testWidgets('no challenge running: no banner', (tester) async {
    await openExplore(tester, FakePosts());
    expect(find.byKey(const Key('challenge-banner-ididittoday')), findsNothing);
    expect(find.text('Share what you did today!'), findsNothing);
  });

  testWidgets('a hashtag opens its posts', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [
      postJson('a', text: 'Morning #run', hashtags: ['run']),
    ];
    posts.tagged['run'] = [postJson('t1', text: 'tagged one'), postJson('t2', text: 'tagged two')];
    final app = await openExplore(tester, posts);
    app.container.read(routerProvider).push(hashtagRoute('Run'));
    await settle(tester);
    expect(find.text('#run'), findsOneWidget);
    expect(find.text('tagged one'), findsOneWidget);
    expect(find.text('tagged two'), findsOneWidget);
    app.container.read(routerProvider).push(hashtagRoute('nothing'));
    await settle(tester);
    expect(find.text('Be the first to post with this hashtag.'), findsOneWidget);
  });
}
