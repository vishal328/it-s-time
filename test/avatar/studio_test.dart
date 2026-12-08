import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/avatar/presentation/avatar_studio_screen.dart';
import 'package:vibra_app/features/avatar/vibra_avatar.dart';
import 'package:vibra_app/features/home/home_shell.dart';

import '../helpers.dart';

const saved = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};

Map<String, Object?> catalog({Set<String> premium = const {}}) => {
  'version': 1,
  'parts': {
    for (final e in VibraAvatarKit.options.entries)
      e.key: [
        for (final v in e.value) {'value': v, 'premium': premium.contains('${e.key}/$v')},
      ],
  },
};

class Api {
  Map<String, Object?> avatar = Map.of(saved);
  final patches = <Map<String, Object?>>[];
  FakeResponse? patchAnswer;
  Set<String> premium = {};

  FakeResponse call(RequestOptions o) {
    if (isPath(o, 'config')) return FakeResponse(200, publicConfig());
    if (isPath(o, 'catalog/avatar-parts')) return FakeResponse(200, catalog(premium: premium));
    if (isPath(o, 'me/avatar') && o.method == 'GET') return FakeResponse(200, avatar);
    if (isPath(o, 'me/avatar') && o.method == 'PATCH') {
      final body = (jsonDecode(o.data as String) as Map).cast<String, Object?>();
      patches.add(body);
      if (patchAnswer != null) return patchAnswer!;
      avatar = body;
      return FakeResponse(200, body);
    }
    return const FakeResponse(404, {'code': 'NOT_FOUND', 'message': '', 'details': null});
  }
}

Future<Api> openStudio(WidgetTester tester, {Api? api}) async {
  final server = api ?? Api();
  final app = await pumpVibraApp(tester, server: server.call);
  app.container.read(routerProvider).push(Routes.avatarStudio);
  await settle(tester);
  return server;
}

Future<void> openTab(WidgetTester tester, String part) async {
  final tab = find.byKey(Key('studio-tab-$part'));
  await tester.ensureVisible(tab);
  await tester.pump();
  await tester.tap(tab);
}

AvatarConfig stage(WidgetTester tester) => tester.widget<VibraAvatar>(find.byKey(const Key('studio-avatar'))).config;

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

  testWidgets('shows the saved avatar, edits a part and saves it', (tester) async {
    final api = await openStudio(tester);
    expect(find.byType(AvatarStudioScreen), findsOneWidget);
    expect(find.text('Avatar Studio'), findsOneWidget);
    expect(stage(tester).toJson(), saved);
    for (final label in ['Body', 'Color', 'Eyes', 'Mouth', 'Head', 'Extras', 'Background']) {
      expect(find.text(label), findsOneWidget);
    }
    await openTab(tester, 'eyes');
    await settle(tester);
    await tester.tap(find.byKey(const Key('studio-opt-eyes-wink')));
    await settle(tester);
    expect(stage(tester).eyes, 'wink');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(api.patches.single, {...saved, 'eyes': 'wink'});
    expect(find.textContaining('Avatar saved'), findsOneWidget);
    expect(find.byType(AvatarStudioScreen), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('close discards the draft; reset goes back to the saved avatar', (tester) async {
    final api = await openStudio(tester);
    await openTab(tester, 'top');
    await settle(tester);
    await tester.tap(find.byKey(const Key('studio-opt-top-halo')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('studio-reset')));
    await settle(tester);
    expect(stage(tester).top, 'none');
    await tester.tap(find.byKey(const Key('studio-opt-top-horns')));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.byType(AvatarStudioScreen), findsNothing);
    expect(api.patches, isEmpty);
  });

  testWidgets('randomize never picks a premium option, and premium options are locked', (tester) async {
    final api = Api()..premium = {'top/halo', 'top/horns', 'top/ears', 'top/antenna', 'top/sprout'};
    final server = await openStudio(tester, api: api);
    for (var i = 0; i < 25; i++) {
      await tester.tap(find.byKey(const Key('studio-randomize')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(stage(tester).top, 'none');
    }
    await openTab(tester, 'top');
    await settle(tester);
    expect(find.bySemanticsLabel('halo, locked (VIP)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('studio-opt-top-halo')));
    await settle(tester);
    expect(stage(tester).top, 'none');
    expect(server.patches, isEmpty);
  });

  testWidgets('a refused save says why and stays open', (tester) async {
    final api = Api()..patchAnswer = const FakeResponse(403, {'code': 'PREMIUM_REQUIRED', 'message': 'VIP', 'details': null});
    await openStudio(tester, api: api);
    await openTab(tester, 'body');
    await settle(tester);
    await tester.tap(find.byKey(const Key('studio-opt-body-tall')));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('That option is for VIP members.'), findsOneWidget);
    expect(find.byType(AvatarStudioScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}
