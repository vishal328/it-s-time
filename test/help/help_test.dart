// S-04 in the app: every Settings row opens a working screen. Help center articles, a CMS page,
// Contact support into a ticket thread, About with What's new, the re-accept sheet, Clear cache.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/db/app_database.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/auth/presentation/welcome_screen.dart' show legalLinkOpenerProvider;
import 'package:vibra_app/features/help/help_screens.dart' show HelpScreen;

import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import '../settings/account_test.dart' show tapSetting;

const _ticket = '00000000-0000-4000-8000-000000000888';

class FakeHelp {
  final profile = FakeProfile();
  final calls = <String>[];
  List<Map<String, Object?>> pending = [];
  final accepted = <Map>[];

  FakeResponse call(RequestOptions o) {
    final path = o.path.replaceFirst(RegExp('^.*/api/v1'), '');
    Map body() => (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
    if (path == '/legal/pending') return FakeResponse(200, {'items': pending});
    if (path == '/legal/accept') {
      accepted.add(body());
      pending = [];
      return const FakeResponse(204, null);
    }
    if (path == '/help/faq') {
      return const FakeResponse(200, {
        'categories': [
          {
            'key': 'getting_started',
            'title': 'Getting started',
            'articles': [
              {'id': 1, 'title': 'How do message requests work?'},
              {'id': 2, 'title': 'What is SOULMATE?'},
            ],
          },
        ],
      });
    }
    if (path == '/help/articles/1') {
      return const FakeResponse(200, {'id': 1, 'title': 'How do message requests work?', 'body': 'Accept to start chatting.'});
    }
    if (path.startsWith('/pages/')) {
      final key = path.split('/').last;
      return FakeResponse(200, {
        'key': key,
        'title': 'Terms of use',
        'body': '# Terms of use\n\nYou must be 18 or older.\n\n- Be kind\n- Be real',
        'version': 2,
        'updatedAt': '2026-12-01T09:00:00.000Z',
      });
    }
    if (path == '/changelog') {
      return const FakeResponse(200, {
        'items': [
          {
            'version': '1.0.0',
            'date': '2026-12-01',
            'notes': ['Avatar profiles and tags'],
          },
        ],
      });
    }
    final ticket = {
      'id': _ticket,
      'subject': 'Photo upload fails',
      'status': 'open',
      'createdAt': '2026-12-01T09:00:00.000Z',
      'updatedAt': '2026-12-01T09:00:00.000Z',
    };
    if (path == '/support/tickets' && o.method == 'POST') {
      calls.add('POST ${jsonEncode(body())}');
      return FakeResponse(201, ticket);
    }
    if (path == '/support/tickets/$_ticket') {
      return FakeResponse(200, {
        ...ticket,
        'user': {'id': '00000000-0000-4000-8000-000000000001', 'handle': 'aarav'},
        'appVersion': '1.0.0',
        'messages': [
          {'id': '1', 'fromStaff': false, 'body': 'It spins forever', 'createdAt': '2026-12-01T09:00:00.000Z'},
          {'id': '2', 'fromStaff': true, 'body': 'Please update', 'createdAt': '2026-12-01T10:00:00.000Z'},
        ],
      });
    }
    return profile.call(o);
  }
}

void main() {
  Future<({FakeHelp server, dynamic app})> openSettings(WidgetTester tester, {FakeHelp? server}) async {
    final s = server ?? FakeHelp();
    final app = await pumpVibraApp(tester, server: s.call);
    await settle(tester);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'profile-settings');
    return (server: s, app: app);
  }

  testWidgets('Help center: articles from the server, one opens; a page shows its formatting', (tester) async {
    await openSettings(tester);
    await tapSetting(tester, 'settings-help');
    expect(find.text('How can we help?'), findsOneWidget);
    expect(find.text('What is SOULMATE?'), findsOneWidget);
    await tapKey(tester, 'help-article-1');
    expect(find.text('Accept to start chatting.'), findsOneWidget);
    Navigator.of(tester.element(find.text('Accept to start chatting.'))).pop();
    await settle(tester);
    Navigator.of(tester.element(find.byType(HelpScreen))).pop();
    await settle(tester);
    await tapSetting(tester, 'settings-terms');
    expect(find.text('You must be 18 or older.'), findsOneWidget);
    expect(find.text('Be kind'), findsOneWidget);
  });

  testWidgets('Contact support sends a ticket and opens its thread with the reply', (tester) async {
    final (:server, :app) = await openSettings(tester);
    await tapSetting(tester, 'settings-help');
    await tapKey(tester, 'help-contact');
    await tester.enterText(find.byKey(const Key('contact-subject')), 'Photo upload fails');
    await tester.enterText(find.byKey(const Key('contact-body')), 'It spins forever');
    await tapKey(tester, 'contact-send');
    expect(server.calls.single, contains('"subject":"Photo upload fails"'));
    expect(find.text('Please update'), findsOneWidget);
    expect(find.text('Vibra support'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets("About shows the version and What's new", (tester) async {
    await openSettings(tester);
    await tapSetting(tester, 'settings-about');
    expect(find.byKey(const Key('about-sheet')), findsOneWidget);
    expect(find.text("What's new"), findsOneWidget);
    expect(find.textContaining('Avatar profiles and tags'), findsOneWidget);
  });

  testWidgets('changed Terms: Home asks to accept, and Accept saves it', (tester) async {
    final server = FakeHelp()
      ..pending = [
        {'key': 'terms', 'title': 'Terms of use', 'version': 2},
      ];
    await pumpVibraApp(tester, server: server.call);
    await settle(tester);
    expect(find.byKey(const Key('legal-sheet')), findsOneWidget);
    expect(find.text('Read Terms of use'), findsOneWidget);
    await tapKey(tester, 'legal-accept');
    await settle(tester);
    expect(server.accepted.single, {'key': 'terms', 'version': 2});
    expect(find.byKey(const Key('legal-sheet')), findsNothing);
  });

  testWidgets('Clear cache empties the cached chats', (tester) async {
    final (:server, :app) = await openSettings(tester);
    final db = app.container.read(databaseProvider) as AppDatabase;
    await tester.runAsync(
      () => db
          .into(db.cachedChats)
          .insert(CachedChatsCompanion.insert(owner: 'u', id: 'c1', json: '{}', pinned: false, sortAt: DateTime(2026), unread: 0)),
    );
    await tapSetting(tester, 'settings-clear-cache');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(await tester.runAsync(() => db.select(db.cachedChats).get()), isEmpty);
    expect(find.textContaining('Cache cleared'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('BR-09: Help links open the public pages in an in-app browser', (tester) async {
    final opened = <Uri>[];
    final app = await pumpVibraApp(
      tester,
      server: FakeHelp().call,
      overrides: [
        legalLinkOpenerProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
      ],
    );
    await settle(tester);
    app.container.read(routerProvider).push(helpRouteForTest);
    await settle(tester);
    await tester.scrollUntilVisible(find.byKey(const Key('help-link-delete')), 200, scrollable: find.byType(Scrollable).last);
    await tapKey(tester, 'help-link-privacy');
    await tapKey(tester, 'help-link-delete');
    expect(opened.map((u) => '$u'), ['https://vibra.test/privacy', 'https://vibra.test/delete-account']);
  });
}

const helpRouteForTest = '/help';
