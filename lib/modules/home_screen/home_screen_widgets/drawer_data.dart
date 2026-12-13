import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/modules/compass/compass_screen.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/goals/goals_list_screen.dart';
import 'package:its_time/modules/notes/note_repository.dart';
import 'package:its_time/modules/notes/notes_list_screen.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_list_screen.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/settings/edit_profile_screen.dart';
import 'package:its_time/modules/settings/settings_screen.dart';
import 'package:its_time/modules/stopwatch/stopwatch_screen.dart';

/// Everything the drawer can open.
enum DrawerDestination {
  home,
  alarms,
  locationAlarms,
  reminders,
  goals,
  notes,
  compass,
  stopwatch,
  settings,
  editProfile,
}

/// Live counts on the drawer rows. A count of 0 hides its badge.
@immutable
class DrawerCounts {
  const DrawerCounts({
    this.alarms = 0,
    this.locationAlarms = 0,
    this.reminders = 0,
    this.goals,
    this.notes = 0,
  });

  /// Alarms switched on.
  final int alarms;

  /// Location alarms switched on.
  final int locationAlarms;

  /// Upcoming reminders that are not done.
  final int reminders;

  /// Active goals. Null while the Goals feature isn't built: the row is
  /// hidden instead of showing a dead link.
  final int? goals;

  /// All notes.
  final int notes;

  @override
  bool operator ==(Object other) =>
      other is DrawerCounts &&
      other.alarms == alarms &&
      other.locationAlarms == locationAlarms &&
      other.reminders == reminders &&
      other.goals == goals &&
      other.notes == notes;

  @override
  int get hashCode =>
      Object.hash(alarms, locationAlarms, reminders, goals, notes);
}

/// Counts shown on the drawer, watched live from the repositories.
final drawerCountsProvider = Provider<DrawerCounts>(
  (ref) => DrawerCounts(
    alarms: ref.watch(
      alarmsProvider.select((l) => l.where((a) => a.enabled).length),
    ),
    reminders: upcomingCount(ref.watch(remindersProvider)),
    goals: ref.watch(goalsProvider.select((s) => s.active.length)),
    locationAlarms: ref.watch(activeLocationAlarmsProvider).length,
    notes: ref.watch(notesProvider).length,
  ),
);

/// Screen for each drawer destination. A destination without an entry
/// isn't built yet: tapping it shows "Coming soon". Register a screen here
/// when its feature lands. Home is never pushed (the drawer just closes).
final drawerScreensProvider = Provider<Map<DrawerDestination, WidgetBuilder>>(
  (ref) => {
    DrawerDestination.alarms: (_) => const AlarmListScreen(),
    DrawerDestination.reminders: (_) => const ReminderListScreen(),
    DrawerDestination.locationAlarms: (_) => const LocationListScreen(),
    DrawerDestination.goals: (_) => const GoalsListScreen(),
    DrawerDestination.notes: (_) => const NotesListScreen(),
    DrawerDestination.compass: (_) => const CompassScreen(),
    DrawerDestination.stopwatch: (_) => const StopwatchScreen(),
    DrawerDestination.settings: (_) => const SettingsScreen(),
    DrawerDestination.editProfile: (_) => const EditProfileScreen(),
  },
);
