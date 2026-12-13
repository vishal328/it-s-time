import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/main_shell.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/modules/compass/compass_screen.dart';
import 'package:its_time/modules/compass/compass_sources.dart';
import 'package:its_time/modules/alarms/alarm_edit_screen.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/home_screen/home_screen.dart';
import 'package:its_time/modules/home_screen/home_screen_widgets/home_drawer.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/modules/notes/note_editor_screen.dart';
import 'package:its_time/modules/notes/notes_list_screen.dart';
import 'package:its_time/modules/quick_add/quick_add_sheet.dart';
import 'package:its_time/modules/stopwatch/stopwatch_screen.dart';

import 'compass/compass_fakes.dart';
import 'notes/sample_notes.dart';
import 'test_helpers.dart';

Future<void> openHome(WidgetTester tester, {Widget? screen}) async {
  await setPhoneSize(tester);
  await pumpScreen(
    tester,
    screen ?? const HomeScreen(),
    prefs: {
      'locale': 'en',
      'user_name': 'Aarav',
      'notes': notesJson(sampleNotes),
    },
    overrides: [
      compassStreamProvider.overrideWithValue(null),
      compassLocationProvider.overrideWithValue(FakeLocation()),
    ],
  );
}

/// The tab button with [label] inside the dock.
Finder tab(String label) => find.descendant(
  of: find.byType(AppTabBar),
  matching: find.bySemanticsLabel(label),
);

/// The bar's + (Home's top bar has a Quick add button too).
Finder barPlus() => tab('Quick add');

bool isSelected(WidgetTester tester, String label) =>
    tester.getSemantics(tab(label)).flagsCollection.isSelected.toString() ==
    'Tristate.isTrue';

void main() {
  test('design sizes at 390 px; tighter on narrow phones', () {
    // 390 - 2 × 20 margins.
    expect(AppTabBar.dockMetrics(350), (52.0, 8.0));
    final (tab360, gap360) = AppTabBar.dockMetrics(320);
    expect(4 * tab360 + 3 * gap360 + 30 + 12 + 62, lessThanOrEqualTo(320));
    expect(tab360, 52);
    final (tabTiny, _) = AppTabBar.dockMetrics(260);
    expect(tabTiny, 44);
  });

  testWidgets('Home: four tabs and +, dot on Home', (tester) async {
    await openHome(tester);
    for (final l in ['Home', 'Alarms', 'Reminders', 'Notes']) {
      expect(tab(l), findsOneWidget, reason: l);
    }
    expect(barPlus(), findsOneWidget);
    expect(isSelected(tester, 'Home'), isTrue);
    expect(isSelected(tester, 'Notes'), isFalse);
    // Bar sits 18 above the bottom (no home indicator), dock 20 from the left.
    final plus = tester.getRect(barPlus());
    expect(plus.size, const Size(62, 62));
    expect(plus.right, 390 - 20);
    expect(plus.bottom, 844 - 18);
  });

  testWidgets('Notes tab opens Notes with the dot on Notes; Home goes back', (
    tester,
  ) async {
    await openHome(tester);
    await tester.tap(tab('Notes'));
    await tester.pumpAndSettle();
    expect(find.byType(NotesListScreen), findsOneWidget);
    expect(isSelected(tester, 'Notes'), isTrue);
    expect(isSelected(tester, 'Home'), isFalse);

    await tester.tap(tab('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(NotesListScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Alarms tab opens Alarms; Back returns to Home', (tester) async {
    await openHome(tester);
    await tester.tap(tab('Alarms'));
    await tester.pumpAndSettle();
    expect(find.byType(AlarmListScreen), findsOneWidget);
    expect(isSelected(tester, 'Alarms'), isTrue);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(AlarmListScreen), findsNothing);
  });

  testWidgets('tapping the active tab again scrolls to the top', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final many = [
      for (var i = 0; i < 3; i++)
        for (final n in sampleNotes)
          Note.fromJson({...n.toJson(), 'id': '${n.id}$i'}),
    ];
    await pumpScreen(
      tester,
      const NotesListScreen(),
      prefs: {'locale': 'en', 'notes': notesJson(many)},
    );
    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    final pos = tester.state<ScrollableState>(scrollable).position;
    pos.jumpTo(pos.maxScrollExtent);
    await tester.pump();
    expect(pos.pixels, greaterThan(0));
    await tester.tap(tab('Notes'));
    await tester.pumpAndSettle();
    expect(pos.pixels, 0);
  });

  testWidgets('+ opens Quick add; Note, Stopwatch and Compass open', (
    tester,
  ) async {
    await openHome(tester);
    Future<void> openSheet() async {
      await tester.tap(barPlus());
      await tester.pumpAndSettle();
      expect(find.byType(QuickAddSheet), findsOneWidget);
    }

    await openSheet();
    for (final s in [
      'What do you want to add?',
      'Alarm',
      'Ring at a set time',
      'Reminder',
      'A nudge at the right time',
      'Location alarm',
      'Ring when you arrive',
      'Note',
      'Jot something down',
      'Stopwatch',
      'Compass',
    ]) {
      expect(
        find.descendant(of: find.byType(QuickAddSheet), matching: find.text(s)),
        findsOneWidget,
        reason: s,
      );
    }
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(QuickAddSheet), findsNothing);

    await openSheet();
    await tester.tap(find.text('Note'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    await openSheet();
    await tester.tap(
      find.descendant(
        of: find.byType(QuickAddSheet),
        matching: find.text('Stopwatch'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StopwatchScreen), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    await openSheet();
    await tester.tap(
      find.descendant(
        of: find.byType(QuickAddSheet),
        matching: find.text('Compass'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CompassScreen), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    await openSheet();
    await tester.tap(find.text('Alarm'));
    await tester.pumpAndSettle();
    expect(find.byType(AlarmEditScreen), findsOneWidget);
    expect(find.text('New alarm'), findsOneWidget);
  });

  testWidgets('Quick add → Note on the Notes tab offers Undo after delete', (
    tester,
  ) async {
    await openHome(tester);
    await tester.tap(tab('Notes'));
    await tester.pumpAndSettle();
    await tester.tap(barPlus());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'From quick add');
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.bySemanticsLabel('Delete note'));
    await tester.pumpAndSettle();
    expect(find.text('Note deleted'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('the bar hides while the keyboard is open', (tester) async {
    await openHome(tester);
    await tester.tap(tab('Notes'));
    await tester.pumpAndSettle();
    expect(barPlus(), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(barPlus(), findsNothing);
    expect(tab('Home'), findsNothing);
    tester.view.resetViewInsets();
    await tester.pump();
    expect(barPlus(), findsOneWidget);
  });

  testWidgets('with a home indicator the gap is inset + 4', (tester) async {
    await setPhoneSize(tester);
    tester.view.padding = const FakeViewPadding(top: 88, bottom: 68);
    await pumpScreen(tester, const HomeScreen());
    final plus = tester.getRect(barPlus());
    // 34 + 4 = 38 above the bottom.
    expect(plus.bottom, 844 - 38);
  });

  group('in the app shell', () {
    Future<void> openShell(WidgetTester tester) =>
        openHome(tester, screen: const MainShell());

    NavigatorState nav(WidgetTester tester) =>
        tester.state<NavigatorState>(find.byType(Navigator).first);

    testWidgets('tabs switch in place: one bar, no page pushed', (
      tester,
    ) async {
      await openShell(tester);
      final bar = tester.element(tab('Home'));
      await tester.tap(tab('Notes'));
      await tester.pumpAndSettle();
      expect(find.byType(NotesListScreen), findsOneWidget);
      expect(isSelected(tester, 'Notes'), isTrue);
      expect(isSelected(tester, 'Home'), isFalse);
      expect(nav(tester).canPop(), isFalse);
      // The very same bar, not a new page's copy.
      expect(identical(tester.element(tab('Home')), bar), isTrue);
      expect(barPlus(), findsOneWidget);
      // Same spot as on a standalone screen.
      expect(tester.getRect(barPlus()).bottom, 844 - 18);

      await tester.tap(tab('Reminders'));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderListScreen), findsOneWidget);
      expect(isSelected(tester, 'Reminders'), isTrue);
      expect(nav(tester).canPop(), isFalse);
    });

    testWidgets('a tab keeps its scroll position when you come back', (
      tester,
    ) async {
      await openShell(tester);
      await tester.tap(tab('Notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField).first);
      await tester.enterText(find.byType(TextField).first, 'gro');
      await tester.pumpAndSettle();
      await tester.tap(tab('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(NotesListScreen), findsNothing);
      await tester.tap(tab('Notes'));
      await tester.pumpAndSettle();
      expect(find.text('gro'), findsOneWidget);
    });

    testWidgets('Android back returns to Home', (tester) async {
      await openShell(tester);
      await tester.tap(tab('Notes'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(isSelected(tester, 'Home'), isTrue);
      expect(find.byType(NotesListScreen), findsNothing);
    });

    testWidgets('tab headers have Menu, not Back; the drawer covers the bar', (
      tester,
    ) async {
      await openShell(tester);
      for (final t in ['Alarms', 'Reminders', 'Notes']) {
        await tester.tap(tab(t));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Back'), findsNothing, reason: t);
        expect(
          find.bySemanticsLabel('Open navigation menu'),
          findsOneWidget,
          reason: t,
        );
      }
      await tester.tap(find.bySemanticsLabel('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeDrawer), findsOneWidget);
      // The bar is under the drawer's scrim: a tap on it (right of the
      // 312 px drawer) only closes the drawer, it doesn't open Quick add.
      await tester.tapAt(Offset(370, tester.getCenter(tab('Home')).dy));
      await tester.pumpAndSettle();
      expect(isSelected(tester, 'Notes'), isTrue);
      expect(find.byType(HomeDrawer), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);

      // Drawer → Home goes to the Home tab.
      await tester.tap(find.bySemanticsLabel('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(HomeDrawer),
          matching: find.text('Home'),
        ),
      );
      await tester.pumpAndSettle();
      expect(isSelected(tester, 'Home'), isTrue);
    });

    testWidgets('Alarms is a tab: no page pushed, dot on Alarms', (
      tester,
    ) async {
      await openShell(tester);
      await tester.tap(tab('Alarms'));
      await tester.pumpAndSettle();
      expect(find.byType(AlarmListScreen), findsOneWidget);
      expect(isSelected(tester, 'Alarms'), isTrue);
      expect(nav(tester).canPop(), isFalse);
    });

    testWidgets('reselect scrolls the shown tab to the top', (tester) async {
      await openShell(tester);
      await tester.tap(tab('Notes'));
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(
            of: find.byType(NotesListScreen),
            matching: find.byType(Scrollable),
          )
          .last;
      final pos = tester.state<ScrollableState>(scrollable).position;
      pos.jumpTo(pos.maxScrollExtent);
      await tester.pump();
      await tester.tap(tab('Notes'));
      await tester.pumpAndSettle();
      expect(pos.pixels, 0);
    });

    testWidgets('Quick add → Note on Notes uses the tab (Undo shows)', (
      tester,
    ) async {
      await openShell(tester);
      await tester.tap(tab('Notes'));
      await tester.pumpAndSettle();
      await tester.tap(barPlus());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'From quick add');
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.bySemanticsLabel('Delete note'));
      await tester.pumpAndSettle();
      expect(find.text('Note deleted'), findsOneWidget);
    });

    testWidgets('a tab tapped on a pushed screen closes it', (tester) async {
      await openShell(tester);
      await tester.tap(barPlus());
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(QuickAddSheet),
          matching: find.text('Stopwatch'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StopwatchScreen), findsOneWidget);
      await AppNavigation.openNotes(
        tester.element(find.byType(StopwatchScreen)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NotesListScreen), findsOneWidget);
    });
  });
}
