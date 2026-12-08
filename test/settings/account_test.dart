// S-03 in the app: S24's Account card and Log out, S30 Account (method, date of birth, Download my
// data, Delete account) and S28 Block list (Unblock, empty state).
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/router/router.dart';

import '../auth/welcome_test.dart' show FakeSocial;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

const _avatar = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};
const _leela = '00000000-0000-4000-8000-000000000555';

class FakeAccount {
  final profile = FakeProfile();
  final calls = <String>[];
  List<Map<String, Object?>> blocked = [
    {'id': _leela, 'handle': 'leela', 'displayName': 'Leela', 'flag': '🇮🇳', 'avatar': _avatar, 'blockedAt': '2026-12-01T09:00:00.000Z'},
  ];

  FakeResponse call(RequestOptions o) {
    final path = o.path.replaceFirst(RegExp('^.*/api/v1'), '');
    if (path.startsWith('/me/account') ||
        path.startsWith('/me/delete') ||
        path.startsWith('/me/export') ||
        path.startsWith('/blocks') ||
        path.startsWith('/auth/logout')) {
      calls.add('${o.method} $path');
    }
    if (path == '/me/account') {
      return const FakeResponse(200, {
        'loginMethods': [
          {'provider': 'google', 'email': 'me@example.com'},
        ],
        'dateOfBirth': '2000-05-17',
        'createdAt': '2026-11-01T09:00:00.000Z',
      });
    }
    if (path == '/me/export' && o.method == 'POST') {
      return const FakeResponse(202, {
        'id': '00000000-0000-4000-8000-000000000777',
        'status': 'pending',
        'createdAt': '2026-12-02T09:00:00.000Z',
        'downloadUrl': null,
        'expiresAt': null,
      });
    }
    if (path == '/me/delete') return const FakeResponse(200, {'deleteOn': '2027-01-01T09:00:00.000Z'});
    if (path == '/auth/logout') return const FakeResponse(204, null);
    if (path == '/blocks') return FakeResponse(200, {'items': blocked, 'nextCursor': null});
    if (path.startsWith('/blocks/') && o.method == 'DELETE') {
      blocked = blocked.where((b) => !path.endsWith(b['id']! as String)).toList();
      return const FakeResponse(204, null);
    }
    return profile.call(o);
  }
}

void main() {
  Future<({FakeAccount server, dynamic app})> openSettings(WidgetTester tester, {FakeSocial? social}) async {
    final server = FakeAccount();
    final app = await pumpVibraApp(tester, server: server.call, social: social);
    await settle(tester);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'profile-settings');
    return (server: server, app: app);
  }

  testWidgets('S30: method and date of birth; Download my data asks the server and says it will email', (tester) async {
    final (:server, :app) = await openSettings(tester);
    await tapSetting(tester, 'settings-account');
    expect(find.text('Google'), findsOneWidget);
    expect(find.textContaining('2000'), findsOneWidget);
    await tapKey(tester, 'account-export');
    expect(server.calls, contains('POST /me/export'));
    expect(find.text("We'll email you a link when your data is ready."), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('S30: Delete account asks first, then signs this phone out', (tester) async {
    final (:server, :app) = await openSettings(tester);
    await tapSetting(tester, 'settings-account');
    await tapKey(tester, 'account-delete');
    expect(find.text('Delete account?'), findsOneWidget);
    expect(server.calls, isNot(contains('POST /me/delete')));
    await tapKey(tester, 'account-delete-confirm');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(server.calls, contains('POST /me/delete'));
    expect(app.container.read(sessionProvider).status, SessionStatus.signedOut);
  });

  testWidgets('S24: Log out asks first, ends the session on the server, in Firebase and on the phone', (tester) async {
    final social = FakeSocial();
    final (:server, :app) = await openSettings(tester, social: social);
    await tapSetting(tester, 'settings-logout');
    expect(find.text('Log out?'), findsOneWidget);
    await tapSetting(tester, 'settings-logout-confirm');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(server.calls, contains('POST /auth/logout'));
    expect(social.signedOut, 1); // Firebase and Google sign out too
    expect(app.container.read(sessionProvider).status, SessionStatus.signedOut);
  });

  testWidgets('S28: the people you blocked; Unblock removes them; then the empty state', (tester) async {
    final (:server, :app) = await openSettings(tester);
    await tapSetting(tester, 'settings-blocked');
    expect(find.text('🇮🇳 Leela'), findsOneWidget);
    await tapKey(tester, 'unblock-$_leela');
    expect(server.calls, contains('DELETE /blocks/$_leela'));
    expect(find.text('🇮🇳 Leela'), findsNothing);
    expect(find.text('No blocked users'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}

/// Settings is longer than the test screen: scroll to the row, then tap it.
Future<void> tapSetting(WidgetTester tester, String key) async {
  await tester.scrollUntilVisible(find.byKey(Key(key)), 200, scrollable: find.byType(Scrollable).last);
  await tapKey(tester, key);
}
