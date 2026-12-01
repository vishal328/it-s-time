// S-01 in the app: Report (reasons from the server, "Something else" asks for a note) and Block on
// S07; Block pops back and the profile is gone.
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/profile/presentation/user_profile_screen.dart';

import '../chats/chat_list_test.dart' show FakeChats, requestItem, uid;
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;
import '../profile/user_profile_test.dart' show omarId, server;

class FakeSafety {
  final base = server();
  final reports = <Map>[];
  final blocks = <Map>[];

  FakeResponse call(RequestOptions o) {
    Map body() => (o.data is String ? jsonDecode(o.data as String) : o.data) as Map;
    if (isPath(o, 'report-reasons')) {
      return const FakeResponse(200, {
        'items': [
          {'key': 'spam', 'label': 'Spam or scam'},
          {'key': 'harassment', 'label': 'Harassment'},
          {'key': 'under_18', 'label': 'Under 18'},
          {'key': 'other', 'label': 'Something else'},
        ],
      });
    }
    if (isPath(o, 'reports') && o.method == 'POST') {
      reports.add(body());
      return const FakeResponse(201, {'id': '00000000-0000-4000-8000-000000000999'});
    }
    if (isPath(o, 'blocks') && o.method == 'POST') {
      blocks.add(body());
      return const FakeResponse(204, null);
    }
    return base(o);
  }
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

  Future<FakeSafety> openOmar(WidgetTester tester) async {
    final fake = FakeSafety();
    final app = await pumpVibraApp(tester, server: fake.call);
    app.container.read(routerProvider).push('/users/$omarId');
    await settle(tester);
    await tester.tap(find.byKey(const Key('user-more')));
    await settle(tester);
    return fake;
  }

  testWidgets('S07 Report: the reasons from the server; a pick sends the report and thanks you', (tester) async {
    final fake = await openOmar(tester);
    await tester.tap(find.byKey(const Key('user-report')));
    await settle(tester);
    expect(find.text('Report Omar'), findsOneWidget);
    expect(find.text('Your report is anonymous.'), findsOneWidget);
    expect(find.text('Under 18'), findsOneWidget);
    await tester.tap(find.byKey(const Key('report-harassment')));
    await settle(tester);
    expect(fake.reports.single, {'targetType': 'user', 'targetId': omarId, 'reason': 'harassment'});
    expect(find.textContaining("Thanks, we'll review this"), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('Report: Something else asks for a note first', (tester) async {
    final fake = await openOmar(tester);
    await tester.tap(find.byKey(const Key('user-report')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('report-other')));
    await settle(tester);
    expect(find.text('Tell us more'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('report-note')), 'Asked for money');
    await tester.tap(find.byKey(const Key('report-send')));
    await settle(tester);
    expect(fake.reports.single['note'], 'Asked for money');
    expect(fake.reports.single['reason'], 'other');
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('S07 Block: blocks them, says so, and leaves the profile', (tester) async {
    final fake = await openOmar(tester);
    await tester.tap(find.byKey(const Key('user-block')));
    await settle(tester);
    expect(fake.blocks.single, {'userId': omarId});
    expect(find.text('Omar blocked'), findsOneWidget);
    expect(find.byType(UserProfileScreen), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('S12 Block: blocks the sender and the request goes', (tester) async {
    final chats = FakeChats(requests: [requestItem(1)]);
    final profile = FakeProfile();
    final blocked = <Map>[];
    await pumpVibraApp(
      tester,
      server: (o) {
        if (isPath(o, 'blocks') && o.method == 'POST') {
          blocked.add((o.data is String ? jsonDecode(o.data as String) : o.data) as Map);
          chats.requests.clear(); // the server drops it with the block
          return const FakeResponse(204, null);
        }
        return profile.call(o);
      },
      chats: chats.call,
    );
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Chat'));
    await settle(tester);
    await tapKey(tester, 'requests-banner');
    expect(find.text('🇯🇵 Omar, 27'), findsOneWidget);
    await tapKey(tester, 'request-block-${uid(301)}');
    expect(blocked.single['userId'], isNotNull);
    expect(find.text('Omar blocked'), findsOneWidget);
    expect(find.text('🇯🇵 Omar, 27'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });
}
