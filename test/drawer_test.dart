import 'package:flutter/material.dart';

import 'dart:ui' show Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:its_time/modules/avatar_setup/avatar_setup_widgets/profile_avatar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/drawer_data.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/home_drawer.dart';
import 'package:its_time/modules/language_settings/language_screen.dart';
import 'package:its_time/modules/settings/settings_screen.dart';

import 'test_helpers.dart';

/// Stand-in screen for a destination that isn't built yet.
class _Fake extends StatelessWidget {
  const _Fake(this.name);

  final String name;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text('screen:$name')));
}

const sampleCounts = DrawerCounts(
  alarms: 3,
  locationAlarms: 1,
  reminders: 4,
  goals: 4,
  notes: 6,
);

const sampleProfile = <String, Object>{
  'locale': 'en',
  'user_name': 'Aarav',
  'avatar_kind': 'buddy',
  'avatar_buddy': 'owl',
};

final _allScreens = {
  for (final d in DrawerDestination.values)
    if (d != DrawerDestination.home) d: (BuildContext _) => _Fake(d.name),
};

Finder _inDrawer(Finder f) =>
    find.descendant(of: find.byType(HomeDrawer), matching: f);

ScaffoldState _scaffold(WidgetTester tester) =>
    tester.firstState<ScaffoldState>(find.byType(Scaffold));

Future<ProviderContainer> openDrawer(
  WidgetTester tester, {
  DrawerCounts counts = sampleCounts,
  bool withScreens = true,
  Map<DrawerDestination, WidgetBuilder>? screens,
  Map<String, Object> prefs = sampleProfile,
}) async {
  await setPhoneSize(tester);
  final c = await pumpScreen(
    tester,
    const HomeScreen(),
    prefs: prefs,
    overrides: [
      drawerCountsProvider.overrideWithValue(counts),
      if (withScreens)
        drawerScreensProvider.overrideWithValue(screens ?? _allScreens),
    ],
  );
  await tester.tap(find.bySemanticsLabel('Menu').first);
  await tester.pumpAndSettle();
  expect(find.byType(HomeDrawer), findsOneWidget);
  return c;
}

void main() {
  testWidgets('shows the profile, sections, rows and counts', (tester) async {
    await openDrawer(tester);
    for (final s in [
      'Aarav',
      'Edit profile',
      'Plan your day',
      'Home',
      'Alarms',
      'Location alarms',
      'Reminders',
      'Goals',
      'Notes',
      'Compass',
      'Stopwatch',
      'Settings',
      'English',
    ]) {
      expect(
        find.descendant(of: find.byType(HomeDrawer), matching: find.text(s)),
        findsOneWidget,
        reason: s,
      );
    }
    for (final n in ['3', '1', '6']) {
      expect(_inDrawer(find.text(n)), findsOneWidget, reason: n);
    }
    expect(_inDrawer(find.text('4')), findsNWidgets(2));
    expect(find.bySemanticsLabel('Alarms, 3'), findsOneWidget);
    expect(find.bySemanticsLabel('Edit profile, Aarav'), findsOneWidget);
    expect(find.bySemanticsLabel('Close menu'), findsOneWidget);
  });

  testWidgets('Home is the active row', (tester) async {
    await openDrawer(tester);
    final home = tester.getSemantics(find.bySemanticsLabel('Home').last);
    expect(home.flagsCollection.isSelected, Tristate.isTrue);
    final alarms = tester.getSemantics(find.bySemanticsLabel('Alarms, 3'));
    expect(alarms.flagsCollection.isSelected, Tristate.isFalse);
  });

  testWidgets('badges hide at 0; Goals hidden until the feature exists', (
    tester,
  ) async {
    await openDrawer(tester, counts: const DrawerCounts(alarms: 2));
    expect(_inDrawer(find.text('2')), findsOneWidget);
    expect(find.bySemanticsLabel('Alarms, 2'), findsOneWidget);
    expect(_inDrawer(find.bySemanticsLabel('Reminders')), findsOneWidget);
    for (final n in ['0', '1', '3', '4', '6']) {
      expect(_inDrawer(find.text(n)), findsNothing, reason: n);
    }
    expect(find.text('Goals'), findsNothing);
  });

  testWidgets('counts update while the drawer is open', (tester) async {
    await setPhoneSize(tester);
    final counts = StateProvider((ref) => const DrawerCounts());
    final c = await pumpScreen(
      tester,
      const HomeScreen(),
      prefs: sampleProfile,
      overrides: [
        drawerCountsProvider.overrideWith((ref) => ref.watch(counts)),
      ],
    );
    await tester.tap(find.bySemanticsLabel('Menu').first);
    await tester.pumpAndSettle();
    expect(find.text('5'), findsNothing);
    c.read(counts.notifier).state = const DrawerCounts(notes: 5);
    await tester.pump();
    expect(find.bySemanticsLabel('Notes, 5'), findsOneWidget);
  });

  final rows = {
    'Alarms': DrawerDestination.alarms,
    'Location alarms': DrawerDestination.locationAlarms,
    'Reminders': DrawerDestination.reminders,
    'Goals': DrawerDestination.goals,
    'Notes': DrawerDestination.notes,
    'Compass': DrawerDestination.compass,
    'Stopwatch': DrawerDestination.stopwatch,
    'Settings': DrawerDestination.settings,
    'Edit profile': DrawerDestination.editProfile,
  };
  for (final e in rows.entries) {
    testWidgets('tapping ${e.key} closes the drawer and opens it', (
      tester,
    ) async {
      await openDrawer(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(HomeDrawer),
          matching: find.text(e.key),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('screen:${e.value.name}'), findsOneWidget);
      // Back on Home, the drawer is closed.
      Navigator.of(tester.element(find.text('screen:${e.value.name}'))).pop();
      await tester.pumpAndSettle();
      expect(_scaffold(tester).isDrawerOpen, isFalse);
      expect(find.byType(HomeDrawer), findsNothing);
    });
  }

  testWidgets('tapping the avatar opens Edit profile', (tester) async {
    await openDrawer(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(HomeDrawer),
        matching: find.byType(ProfileAvatar),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('screen:editProfile'), findsOneWidget);
  });

  testWidgets('Home just closes the drawer', (tester) async {
    await openDrawer(tester);
    await tester.tap(find.bySemanticsLabel('Home').last);
    await tester.pumpAndSettle();
    expect(_scaffold(tester).isDrawerOpen, isFalse);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.textContaining('screen:'), findsNothing);
  });

  testWidgets('Settings pill opens the Settings screen', (tester) async {
    await openDrawer(tester, withScreens: false);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Aarav'), findsWidgets);
  });

  testWidgets('a screen that is not registered shows Coming soon', (
    tester,
  ) async {
    await openDrawer(tester, screens: const {});
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(_scaffold(tester).isDrawerOpen, isFalse);
    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('close button closes the drawer', (tester) async {
    await openDrawer(tester);
    await tester.tap(find.bySemanticsLabel('Close menu'));
    await tester.pumpAndSettle();
    expect(_scaffold(tester).isDrawerOpen, isFalse);
  });

  testWidgets('scrim tap and Android back close the drawer', (tester) async {
    await openDrawer(tester);
    await tester.tapAt(const Offset(370, 400));
    await tester.pumpAndSettle();
    expect(_scaffold(tester).isDrawerOpen, isFalse);

    await tester.tap(find.bySemanticsLabel('Menu').first);
    await tester.pumpAndSettle();
    expect(_scaffold(tester).isDrawerOpen, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_scaffold(tester).isDrawerOpen, isFalse);
  });

  testWidgets('language pill opens the Language screen', (tester) async {
    await openDrawer(tester);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.byType(LanguageScreen), findsOneWidget);
  });

  testWidgets('initial avatar when no buddy or photo', (tester) async {
    await openDrawer(tester, prefs: const {'locale': 'en', 'user_name': 'Mia'});
    expect(_inDrawer(find.text('M')), findsOneWidget);
    expect(find.bySemanticsLabel('Edit profile, Mia'), findsOneWidget);
  });

  for (final lang in ['de', 'ru', 'hi']) {
    testWidgets('$lang drawer at 360 px, text x1.3: no overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(720, 1600);
      tester.view.devicePixelRatio = 2;
      tester.view.padding = const FakeViewPadding(top: 88);
      addTearDown(tester.view.reset);
      await pumpScreen(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: const HomeScreen(),
          ),
        ),
        prefs: {...sampleProfile, 'locale': lang},
        overrides: [
          drawerCountsProvider.overrideWithValue(
            const DrawerCounts(
              alarms: 12,
              locationAlarms: 1,
              reminders: 104,
              goals: 4,
              notes: 6,
            ),
          ),
        ],
      );
      _scaffold(tester).openDrawer();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Rows keep at least 46 and grow with the text instead of clipping.
      final label = tester.getSize(_inDrawer(find.text('104')));
      final row = tester.getSize(
        find
            .ancestor(
              of: _inDrawer(find.text('104')),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(row.height, greaterThanOrEqualTo(46));
      expect(row.height, greaterThanOrEqualTo(label.height + 8));
    });
  }
}
