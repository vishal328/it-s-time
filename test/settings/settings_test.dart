import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/modules/settings/edit_profile_screen.dart';
import 'package:its_time/modules/settings/settings_screen.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/settings_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';

import '../planner/sample_planner.dart' show FakeTaskScheduler;
import '../reminders/sample_reminders.dart';
import '../test_helpers.dart';

class FakeSettingsPlatform implements SettingsPlatform {
  FakeSettingsPlatform({this.permission = NotificationPermission.granted});

  NotificationPermission permission;
  int permissionAsks = 0;
  int settingsOpened = 0;
  int rated = 0;
  int privacyOpened = 0;

  @override
  Future<NotificationPermission> requestNotifications() async {
    permissionAsks++;
    return permission;
  }

  @override
  Future<void> openAppSettings() async => settingsOpened++;

  @override
  Future<void> rateApp() async => rated++;

  @override
  Future<void> openPrivacyPolicy() async => privacyOpened++;

  @override
  Future<String> version() async => '1.0.0';
}

const profilePrefs = <String, Object>{
  'locale': 'en',
  'user_name': 'Aarav',
  'avatar_kind': 'buddy',
  'avatar_buddy': 'owl',
  'support_id': 'ITS-7K3P-Q9XM',
};

Future<(ProviderContainer, FakeSettingsPlatform)> pumpSettings(
  WidgetTester tester, {
  Map<String, Object> prefs = profilePrefs,
  FakeSettingsPlatform? platform,
}) async {
  await setPhoneSize(tester);
  final p = platform ?? FakeSettingsPlatform();
  final c = await pumpScreen(
    tester,
    const SettingsScreen(),
    prefs: prefs,
    overrides: [settingsPlatformProvider.overrideWithValue(p)],
  );
  await tester.pumpAndSettle();
  return (c, p);
}

bool _switchOn(WidgetTester tester, String label) {
  final s = tester.widget<AppSwitch>(
    find.byWidgetPredicate((w) => w is AppSwitch && w.label == label),
  );
  return s.value;
}

bool _switchEnabled(WidgetTester tester, String label) =>
    tester
        .widget<AppSwitch>(
          find.byWidgetPredicate((w) => w is AppSwitch && w.label == label),
        )
        .onChanged !=
    null;

Finder _switch(String label) =>
    find.byWidgetPredicate((w) => w is AppSwitch && w.label == label);

const _note =
    'Reminders and goal nudges are paused. Alarms still ring, because they '
    'are set by you.';

void main() {
  group('notification switches', () {
    late FakeReminderScheduler reminders;
    late FakeTaskScheduler tasks;

    Future<ProviderContainer> container() async {
      reminders = FakeReminderScheduler();
      tasks = FakeTaskScheduler();
      final p = await fakePrefs({
        AppPrefKeys.reminders: remindersJson(sampleReminders),
        AppPrefKeys.plannerTasks: jsonEncode([
          PlannerTask(
            id: 'call',
            notificationId: 400010,
            title: 'Call',
            start: DateTime(2030, 1, 1, 9),
            remindBefore: Duration.zero,
          ).toJson(),
        ]),
      });
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(p),
          reminderSchedulerProvider.overrideWithValue(reminders),
          taskSchedulerProvider.overrideWithValue(tasks),
        ],
      );
      addTearDown(c.dispose);
      c.read(remindersProvider);
      c.read(tasksProvider);
      return c;
    }

    test('defaults: on, reminder alerts on, goal nudges off', () async {
      final c = await container();
      expect(
        c.read(notificationSettingsProvider),
        const NotificationSettings(),
      );
      expect(c.read(notificationSettingsProvider).goals, isFalse);
    });

    test('off cancels reminders and tasks and keeps them; on puts them '
        'back', () async {
      final c = await container();
      final settings = c.read(notificationSettingsProvider.notifier);
      await settings.setEnabled(false);
      await pumpEventQueue();
      expect(reminders.cancelled, containsAll([1, 2, 3, 4]));
      expect(reminders.scheduled, isEmpty);
      expect(tasks.cancelled, contains(400010));
      expect(c.read(remindersProvider), hasLength(sampleReminders.length));
      expect(c.read(tasksProvider), hasLength(1));

      await settings.setEnabled(true);
      await pumpEventQueue();
      expect(reminders.scheduled.keys, containsAll([1, 2, 3, 4]));
      expect(reminders.scheduled.containsKey(5), isFalse, reason: 'done');
      expect(tasks.scheduled.keys, contains(400010));
    });

    test('a reminder saved while off is not scheduled', () async {
      final c = await container();
      await c.read(notificationSettingsProvider.notifier).setEnabled(false);
      await pumpEventQueue();
      final r = Reminder(
        id: 'new',
        notificationId: 9,
        title: 'New',
        at: DateTime(2030, 1, 1),
      );
      await c.read(remindersProvider.notifier).save(r);
      expect(reminders.scheduled.containsKey(9), isFalse);
      expect(c.read(remindersProvider).any((x) => x.id == 'new'), isTrue);
    });

    test('Reminder alerts off cancels reminders; saved in prefs', () async {
      final c = await container();
      await c.read(notificationSettingsProvider.notifier).setReminders(false);
      await pumpEventQueue();
      expect(reminders.scheduled, isEmpty);
      final prefs = c.read(sharedPreferencesProvider);
      expect(prefs.getBool(AppPrefKeys.notifReminders), isFalse);
      expect(prefs.getBool(AppPrefKeys.notifEnabled), isTrue);
    });
  });

  group('Settings screen', () {
    testWidgets('shows the profile, the rows and the version', (tester) async {
      await pumpSettings(tester);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Aarav'), findsNWidgets(2));
      expect(find.text('Tap to change name or picture'), findsOneWidget);
      for (final s in [
        'Profile',
        'Name',
        'Profile picture',
        'Reminders, goals and tips',
        'Reminder alerts',
        'Goal nudges',
        'Appearance',
        'Theme',
        'Light',
        'Dark',
        'Auto',
        'Language',
        'App language',
        'English',
      ]) {
        expect(find.text(s), findsWidgets, reason: s);
      }
      await tester.scrollUntilVisible(
        find.text("It's Time · Version 1.0.0"),
        200,
      );
      for (final s in ['More', 'Help and feedback', "Rate It's Time"]) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      expect(find.text('Privacy policy'), findsOneWidget);
    });

    testWidgets('master off: sub-switches off, disabled, faded; note shown', (
      tester,
    ) async {
      await pumpSettings(tester);
      expect(find.text(_note), findsNothing);
      expect(_switchOn(tester, 'Reminder alerts'), isTrue);

      await tester.tap(_switch('Notifications'));
      await tester.pumpAndSettle();
      expect(_switchOn(tester, 'Notifications'), isFalse);
      expect(_switchOn(tester, 'Reminder alerts'), isFalse);
      expect(_switchOn(tester, 'Goal nudges'), isFalse);
      expect(_switchEnabled(tester, 'Reminder alerts'), isFalse);
      expect(_switchEnabled(tester, 'Goal nudges'), isFalse);
      expect(find.text(_note), findsOneWidget);
      final faded = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.text('Reminder alerts'),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(faded.opacity, 0.45);
      final semantics = tester.getSemantics(_switch('Goal nudges'));
      expect(semantics.flagsCollection.isEnabled, Tristate.isFalse);
      expect(semantics.flagsCollection.isToggled, isNot(Tristate.isTrue));

      // Tapping a disabled switch does nothing.
      await tester.tap(_switch('Goal nudges'));
      await tester.pumpAndSettle();
      expect(_switchOn(tester, 'Goal nudges'), isFalse);
    });

    testWidgets('turning on asks for permission', (tester) async {
      final (c, p) = await pumpSettings(
        tester,
        prefs: {...profilePrefs, AppPrefKeys.notifEnabled: false},
      );
      await tester.tap(_switch('Notifications'));
      await tester.pumpAndSettle();
      expect(p.permissionAsks, 1);
      expect(c.read(notificationSettingsProvider).enabled, isTrue);
      expect(find.text(_note), findsNothing);
    });

    testWidgets('blocked in the phone: SnackBar with Open settings, stays '
        'off', (tester) async {
      final (c, p) = await pumpSettings(
        tester,
        prefs: {...profilePrefs, AppPrefKeys.notifEnabled: false},
        platform: FakeSettingsPlatform(
          permission: NotificationPermission.permanentlyDenied,
        ),
      );
      await tester.tap(_switch('Notifications'));
      await tester.pumpAndSettle();
      expect(
        find.text('Notifications are off in your phone settings'),
        findsOneWidget,
      );
      expect(c.read(notificationSettingsProvider).enabled, isFalse);
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      expect(p.settingsOpened, 1);
    });

    testWidgets('sub-switches save', (tester) async {
      final (c, _) = await pumpSettings(tester);
      await tester.tap(_switch('Goal nudges'));
      await tester.tap(_switch('Reminder alerts'));
      await tester.pumpAndSettle();
      final s = c.read(notificationSettingsProvider);
      expect(s.goals, isTrue);
      expect(s.reminders, isFalse);
    });

    testWidgets('theme switch changes themeMode at once', (tester) async {
      final (c, _) = await pumpSettings(tester);
      bool selected(String label) =>
          tester
              .getSemantics(find.bySemanticsLabel(label))
              .flagsCollection
              .isSelected ==
          Tristate.isTrue;
      expect(selected('Auto'), isTrue);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(c.read(profileProvider).themeMode, ThemeMode.dark);
      expect(
        c.read(sharedPreferencesProvider).getString(AppPrefKeys.themeMode),
        'dark',
      );
      expect(selected('Dark'), isTrue);
      expect(selected('Auto'), isFalse);
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(c.read(profileProvider).themeMode, ThemeMode.light);
    });

    testWidgets('profile card and Name open Edit profile', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Tap to change name or picture'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);
      await tester.tap(find.byType(SquareBackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Name'));
      await tester.pumpAndSettle();
      final screen = tester.widget<EditProfileScreen>(
        find.byType(EditProfileScreen),
      );
      expect(screen.focusName, isTrue);
      expect(
        tester.testTextInput.isVisible || tester.testTextInput.hasAnyClients,
        isTrue,
      );
    });

    testWidgets('Profile picture opens Change picture', (tester) async {
      await pumpSettings(tester);
      await tester.tap(find.text('Profile picture'));
      await tester.pumpAndSettle();
      expect(find.text('Change picture'), findsOneWidget);
      expect(find.text('Your photo stays on this phone.'), findsOneWidget);
      expect(find.text('Remove picture'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Change picture'), findsNothing);
    });

    testWidgets('Rate and Privacy policy', (tester) async {
      final (_, p) = await pumpSettings(tester);
      await tester.scrollUntilVisible(find.text('Privacy policy'), 200);
      await tester.tap(find.text("Rate It's Time"));
      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();
      expect(p.rated, 1);
      expect(p.privacyOpened, 1);
    });
  });

  group('Edit profile', () {
    Future<ProviderContainer> pumpEdit(WidgetTester tester) async {
      await setPhoneSize(tester);
      final c = await pumpScreen(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const EditProfileScreen(),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        prefs: profilePrefs,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return c;
    }

    testWidgets('shows the name, counter and grid', (tester) async {
      await pumpEdit(tester);
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.text('Your name'), findsWidgets);
      expect(find.text('5/24'), findsOneWidget);
      expect(find.text('Your picture'), findsOneWidget);
      expect(find.text('Photo'), findsOneWidget);
      final owl = tester.getSemantics(find.bySemanticsLabel('Owl'));
      expect(owl.flagsCollection.isSelected, Tristate.isTrue);
    });

    testWidgets('Save updates the store', (tester) async {
      final c = await pumpEdit(tester);
      await tester.enterText(find.byType(TextField), 'Mia');
      await tester.tap(find.bySemanticsLabel('Fox'));
      await tester.pumpAndSettle();
      expect(find.text('3/24'), findsOneWidget);
      // Not saved yet.
      expect(c.read(profileProvider).userName, 'Aarav');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final p = c.read(profileProvider);
      expect(p.userName, 'Mia');
      expect(p.avatarKind, AvatarKind.buddy);
      expect(p.avatarBuddy, 'fox');
      expect(find.byType(EditProfileScreen), findsNothing);
    });

    testWidgets('empty name disables Save', (tester) async {
      final c = await pumpEdit(tester);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();
      final save = tester.getSemantics(find.bySemanticsLabel('Save'));
      expect(save.flagsCollection.isEnabled, Tristate.isFalse);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(c.read(profileProvider).userName, 'Aarav');
    });

    testWidgets('Back without changes leaves at once', (tester) async {
      await pumpEdit(tester);
      await tester.tap(find.byType(SquareBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsNothing);
      expect(find.text('Discard changes?'), findsNothing);
    });

    testWidgets('Back with changes asks; Discard drops them', (tester) async {
      final c = await pumpEdit(tester);
      await tester.enterText(find.byType(TextField), 'Mia');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SquareBackButton));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);

      // Android back asks too.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsNothing);
      expect(c.read(profileProvider).userName, 'Aarav');
    });

    testWidgets('camera badge opens Change picture; Remove goes back to '
        'the initial on Save', (tester) async {
      final c = await pumpEdit(tester);
      await tester.tap(find.bySemanticsLabel('Add a photo').first);
      await tester.pumpAndSettle();
      expect(find.text('Change picture'), findsOneWidget);
      await tester.tap(find.text('Remove picture'));
      await tester.pumpAndSettle();
      expect(c.read(profileProvider).avatarKind, AvatarKind.buddy);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(c.read(profileProvider).avatarKind, AvatarKind.initial);
    });
  });
}
