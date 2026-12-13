import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/main_shell.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/avatar_setup/avatar_setup_screen.dart';
import 'package:its_time/modules/compass/compass_screen.dart';
import 'package:its_time/modules/language_settings/language_screen.dart';
import 'package:its_time/modules/language_setup/language_setup_screen.dart';
import 'package:its_time/modules/name_setup/name_setup_screen.dart';
import 'package:its_time/modules/notes/notes_list_screen.dart';
import 'package:its_time/modules/onboarding/onboarding_screen.dart';
import 'package:its_time/modules/permissions_setup/permissions_setup_screen.dart';
import 'package:its_time/modules/reminders/reminder_edit_screen.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/modules/stopwatch/stopwatch_screen.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Single place for all screen navigation in the app.
///
/// First-run flow: Splash → Language → Onboarding 1–3 → Name → Avatar →
/// Permissions → Home. Steps replace each other; Back buttons replace the
/// current step with the previous one.
class AppNavigation {
  AppNavigation._();

  /// The app's navigator, for opening screens from outside the widget
  /// tree (a tapped notification).
  static final navigatorKey = GlobalKey<NavigatorState>();

  static void goToLanguage(BuildContext context) =>
      Navigator.of(context).pushReplacement(_fade(const LanguageSetupScreen()));

  static void goToOnboarding(BuildContext context, {int initialPage = 0}) =>
      _replace(context, OnboardingScreen(initialPage: initialPage));

  static void goToName(BuildContext context) =>
      _replace(context, const NameSetupScreen());

  static void goToAvatar(BuildContext context) =>
      _replace(context, const AvatarSetupScreen());

  static void goToPermissions(BuildContext context) =>
      _replace(context, const PermissionsSetupScreen());

  static void goToHome(BuildContext context) =>
      Navigator.of(context)
          .pushAndRemoveUntil(_fade(const MainShell()), (_) => false);

  /// In-app Language screen (drawer, Settings). Pushed, so Back and Save
  /// return to where it was opened.
  static Future<void> openLanguage(BuildContext context) =>
      Navigator.of(context).push(appRoute<void>(const LanguageScreen()));

  /// The Notes tab (closing anything pushed on top), or a pushed Notes
  /// screen when there is no tab shell.
  static Future<void> openNotes(BuildContext context) async {
    if (_showTab(context, AppTab.notes)) return;
    await Navigator.of(context).push(appRoute<void>(const NotesListScreen()));
  }

  /// The Alarms tab, or a pushed Alarms screen when there is no tab shell.
  static Future<void> openAlarms(BuildContext context) async {
    if (_showTab(context, AppTab.alarms)) return;
    await Navigator.of(context).push(appRoute<void>(const AlarmListScreen()));
  }

  /// The Reminders tab, on its Planner when [planner]; pushed when there is
  /// no tab shell.
  static Future<void> openReminders(
    BuildContext context, {
    bool planner = false,
  }) async {
    if (_showTab(context, AppTab.reminders, planner: planner)) return;
    await Navigator.of(context).push(
      appRoute<void>(
        ReminderListScreen(
          initialTab: planner ? PlannerTab.planner : PlannerTab.reminders,
        ),
      ),
    );
  }

  static bool _showTab(BuildContext context, AppTab tab, {bool? planner}) {
    final shell = MainShell.current;
    if (shell == null) return false;
    Navigator.of(context).popUntil((r) => r.isFirst);
    shell.select(tab, planner: planner);
    return true;
  }

  /// New reminder (Quick add), or [id]'s editor.
  static Future<void> openReminderEditor(BuildContext context, {String? id}) =>
      Navigator.of(context)
          .push(appRoute<void>(ReminderEditScreen(reminderId: id)));

  static Future<void> openCompass(BuildContext context) =>
      Navigator.of(context).push(appRoute<void>(const CompassScreen()));

  static Future<void> openStopwatch(BuildContext context) =>
      Navigator.of(context).push(appRoute<void>(const StopwatchScreen()));

  static void goBack(BuildContext context) => Navigator.of(context).pop();

  static void _replace(BuildContext context, Widget screen) =>
      Navigator.of(context).pushReplacement(appRoute<void>(screen));

  static Route<void> _fade(Widget screen) => PageRouteBuilder<void>(
    settings: RouteSettings(name: ScreenNames.of(screen)),
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (_, _, _) => screen,
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
