// Trending hashtags on Explore and in the composer, and Explore search: hashtags and people as you
// type (one request after a pause), each opening its page.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/explore/data/search_controller.dart';

import '../chats/chat_list_test.dart' show uid;
import '../helpers.dart';
import '../profile/profile_test.dart' show tapKey;
import 'explore_test.dart' show FakePosts, openExplore;

const _avatar = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};

/// The posts fake, with trending and search answered.
class SearchPosts extends FakePosts {
  SearchPosts({this.trending = const ['travel', 'food']});
  final List<String> trending;
  final searches = <String>[];

  @override
  FakeResponse call(RequestOptions o) {
    if (o.path.endsWith('/hashtags/trending')) {
      return FakeResponse(200, {
        'items': [
          for (final (i, t) in trending.indexed) {'tag': t, 'posts': 10 - i},
        ],
      });
    }
    if (o.path.endsWith('/search')) {
      final q = '${o.queryParameters['q']}';
      searches.add(q);
      if (q == 'zzz') return const FakeResponse(200, {'hashtags': [], 'people': []});
      return FakeResponse(200, {
        'hashtags': [
          {'tag': 'travel', 'posts': 12},
          {'tag': 'travelgram', 'posts': 1},
        ],
        'people': [
          {
            'id': uid(301),
            'handle': 'leela_k',
            'displayName': 'Leela Kapoor',
            'flag': '🇮🇳',
            'avatar': _avatar,
            'verified': true,
            'following': true,
          },
        ],
      });
    }
    return super.call(o);
  }
}

String _top(dynamic app) =>
    (app.container.read(routerProvider) as dynamic).routerDelegate.currentConfiguration.last.matchedLocation as String;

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

  testWidgets('Explore shows the trending hashtags; a chip opens its posts', (tester) async {
    final app = await openExplore(tester, SearchPosts());
    expect(find.byKey(const Key('trending-tags')), findsOneWidget);
    expect(find.text('#travel'), findsOneWidget);
    await tapKey(tester, 'trending-food');
    expect(_top(app), '/hashtags/food');
  });

  testWidgets('no trending hashtags: no row', (tester) async {
    await openExplore(tester, SearchPosts(trending: const []));
    expect(find.byKey(const Key('trending-tags')), findsNothing);
  });

  testWidgets('search: trending before typing, then hashtags and people from one request', (tester) async {
    final posts = SearchPosts();
    final app = await openExplore(tester, posts);
    await tapKey(tester, 'explore-search');
    expect(_top(app), '/search');
    expect(find.byKey(const Key('search-trending-travel')), findsOneWidget);

    // Typing fast: one request, for the last text.
    await tester.enterText(find.descendant(of: find.byKey(const Key('explore-search-field')), matching: find.byType(TextField)), 'tr');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.descendant(of: find.byKey(const Key('explore-search-field')), matching: find.byType(TextField)), 'trav');
    await tester.pump(ExploreSearch.debounce);
    await settle(tester);
    expect(posts.searches, ['trav']);
    expect(find.text('Hashtags'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('12 posts'), findsOneWidget);
    expect(find.text('1 post'), findsOneWidget);
    expect(find.text('Leela Kapoor'), findsOneWidget);
    expect(find.text('@leela_k'), findsOneWidget);

    await tapKey(tester, 'search-tag-travel');
    expect(_top(app), '/hashtags/travel');
    (app.container.read(routerProvider) as dynamic).pop();
    await settle(tester);
    await tapKey(tester, 'search-person-${uid(301)}');
    expect(_top(app), '/users/${uid(301)}');
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
  });

  testWidgets('search: nothing found says so', (tester) async {
    await openExplore(tester, SearchPosts());
    await tapKey(tester, 'explore-search');
    await tester.enterText(find.descendant(of: find.byKey(const Key('explore-search-field')), matching: find.byType(TextField)), 'zzz');
    await tester.pump(ExploreSearch.debounce);
    await settle(tester);
    expect(find.byKey(const Key('search-empty')), findsOneWidget);
    expect(find.text('Nothing found'), findsOneWidget);
  });

  testWidgets('the composer suggests trending hashtags first', (tester) async {
    await openExplore(tester, SearchPosts());
    await tapKey(tester, 'composer-card');
    await tapKey(tester, 'compose-add-tags');
    expect(find.byKey(const Key('suggest-travel')), findsOneWidget);
    expect(find.byKey(const Key('suggest-food')), findsOneWidget);
  });
}
