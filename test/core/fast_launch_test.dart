// Opening fast: with a saved config and a saved (set-up) session the app opens Home without waiting
// for the server; the fresh config and the renewed session follow in the background. The launch intro
// covers the start ("v." to "vibra.") and hands over once the app is ready.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/config/config_repository.dart';
import 'package:vibra_app/core/ui/vibra_loader.dart';
import 'package:vibra_app/features/auth/presentation/welcome_screen.dart';
import 'package:vibra_app/features/home/home_shell.dart';
import 'package:vibra_app/features/launch/launch_screens.dart';

import '../helpers.dart';

FakeResponse config(RequestOptions _) => FakeResponse(200, publicConfig());

void main() {
  testWidgets('saved config and session: Home opens while the server is still answering', (tester) async {
    final db = memoryDb();
    // An earlier launch saved the config.
    await pumpVibraApp(tester, db: db, server: config);
    await tester.pumpWidget(const SizedBox());

    final slow = Completer<void>();
    final app = await pumpVibraApp(
      tester,
      db: db,
      server: config,
      hold: (o) => isPath(o, 'config') || isPath(o, 'auth/refresh') ? slow.future : null,
    );
    expect(find.byType(HomeShell), findsOneWidget);
    expect(app.container.read(configProvider).value!.source, ConfigSource.saved);
    expect(app.container.read(sessionProvider).status, SessionStatus.signedIn);

    slow.complete();
    await settle(tester);
    expect(app.container.read(configProvider).value!.source, isNot(ConfigSource.saved));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the fresh config still wins: maintenance turned on since last time shows right after', (tester) async {
    final db = memoryDb();
    await pumpVibraApp(tester, db: db, server: config);
    await tester.pumpWidget(const SizedBox());

    await pumpVibraApp(
      tester,
      db: db,
      server: (_) => FakeResponse(200, publicConfig(maintenance: true, message: 'Back soon')),
    );
    expect(find.byType(MaintenanceScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a renewal refused in the background signs out', (tester) async {
    final db = memoryDb();
    await pumpVibraApp(tester, db: db, server: config);
    await tester.pumpWidget(const SizedBox());

    await pumpVibraApp(
      tester,
      db: db,
      server: config,
      refresh: () => const FakeResponse(401, {'code': 'REFRESH_TOKEN_REUSED', 'message': 'Sign in again', 'details': null}),
    );
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the launch intro covers the start, lets touches through, and hands over when ready', (tester) async {
    await pumpVibraApp(tester, server: config);
    // A few more frames: the morph moves at most ~1/30 s per frame, then a beat and the fade.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('launch-intro')), findsNothing);
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('the launch intro waits with a loader while the app is not ready (first launch, slow server)', (tester) async {
    final slow = Completer<void>();
    await pumpVibraApp(tester, server: config, signedInAs: null, hold: (o) => isPath(o, 'config') ? slow.future : null);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('launch-intro')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('launch-intro')), matching: find.byType(VibraLoader)), findsOneWidget);

    slow.complete();
    await settle(tester);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('launch-intro')), findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a very slow start: the intro hands over to the app\'s loading screen instead of looking stuck', (tester) async {
    final slow = Completer<void>();
    await pumpVibraApp(tester, server: config, signedInAs: null, hold: (o) => isPath(o, 'config') ? slow.future : null);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('launch-intro')), findsOneWidget);
    // Past LaunchIntro.maxWait (and the fade): gone, the loading screen shows under it.
    for (var i = 0; i < 70; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('launch-intro')), findsNothing);
    expect(find.byType(VibraLoader), findsWidgets);

    slow.complete();
    await settle(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
