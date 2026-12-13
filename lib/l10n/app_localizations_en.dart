// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'It\'s Time';

  @override
  String get tagline => 'Alarms that know where you are';

  @override
  String get chooseLanguageTitle => 'Choose your language';

  @override
  String get chooseLanguageBody =>
      'We picked your phone\'s language. You can change it any time from the menu.';

  @override
  String get searchLanguages => 'Search languages';

  @override
  String get continueLabel => 'Continue';

  @override
  String get onb1Title => 'Wake up right on time';

  @override
  String get onb1Body =>
      'Set alarms in seconds, choose repeat days, and snooze with one tap.';

  @override
  String get onb2Title => 'Never miss your stop';

  @override
  String get onb2Body =>
      'Choose a place on the map. We\'ll ring when you get close, so you can relax on the way.';

  @override
  String get onb3Title => 'Remember what matters';

  @override
  String get onb3Body =>
      'Reminders, notes, a compass and a stopwatch. Everything for your day in one place.';

  @override
  String get letsStart => 'Let\'s start';

  @override
  String stepOf(int current, int total) {
    return '$current of $total';
  }

  @override
  String get skip => 'Skip';

  @override
  String get back => 'Back';

  @override
  String stepLabel(int n, int total) {
    return 'STEP $n OF $total';
  }

  @override
  String get nameTitle => 'What should we call you?';

  @override
  String get nameBody =>
      'We use it to greet you on Home. You can change it any time.';

  @override
  String get yourName => 'Your name';

  @override
  String nameCounter(int count) {
    return '$count/24';
  }

  @override
  String get namePrivacy =>
      'Stays on your phone. No account, phone number or email needed.';

  @override
  String get previewOnHome => 'Preview on Home';

  @override
  String get avatarTitle => 'Pick your wake-up buddy';

  @override
  String get avatarBody =>
      'Choose a buddy or add your own photo. You can change it any time.';

  @override
  String get photo => 'Photo';

  @override
  String get addPhoto => 'Add a photo';

  @override
  String get photoPrivacy => 'Your photo stays on this phone.';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get takePhotoSub => 'Use the camera';

  @override
  String get chooseGallery => 'Choose from gallery';

  @override
  String get chooseGallerySub => 'Pick a photo you already have';

  @override
  String get removePicture => 'Remove picture';

  @override
  String get removePictureSub => 'Go back to your initial';

  @override
  String get cancel => 'Cancel';

  @override
  String get buddyOwl => 'Owl';

  @override
  String get buddyRooster => 'Rooster';

  @override
  String get buddyCat => 'Cat';

  @override
  String get buddyDog => 'Dog';

  @override
  String get buddyFox => 'Fox';

  @override
  String get buddyPanda => 'Panda';

  @override
  String get buddyBunny => 'Bunny';

  @override
  String get buddyPenguin => 'Penguin';

  @override
  String get buddyLion => 'Lion';

  @override
  String get buddyFrog => 'Frog';

  @override
  String get buddyKoala => 'Koala';

  @override
  String get permTitle => 'Two quick permissions';

  @override
  String get permBody =>
      'So your alarms can ring and wake the screen. You can change these any time in Settings.';

  @override
  String get permNotifTitle => 'Notifications';

  @override
  String get permNotifBody =>
      'Needed for alarms and reminders to ring and show on the lock screen.';

  @override
  String get allow => 'Allow';

  @override
  String get permLocTitle => 'Location';

  @override
  String get permLocBody =>
      'Only used for location alarms, and only while one is turned on.';

  @override
  String get allowWhileInUse => 'Allow while in use';

  @override
  String get doLater => 'I\'ll do this later';

  @override
  String get allowed => 'Allowed';

  @override
  String get photoPermissionDenied =>
      'Permission is off. Turn it on in Settings to add a photo.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String stepsDone(int done, int total) {
    return '$done of $total';
  }

  @override
  String get gsLocationSub => 'Ring when you reach your stop';

  @override
  String get tools => 'Tools';

  @override
  String get compass => 'Compass';

  @override
  String get stopwatch => 'Stopwatch';

  @override
  String get menu => 'Menu';

  @override
  String get home => 'Home';

  @override
  String get alarms => 'Alarms';

  @override
  String get reminders => 'Reminders';

  @override
  String get notes => 'Notes';

  @override
  String get addAlarm => 'Add alarm';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get drawerSettings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get appLanguage => 'App language';

  @override
  String phoneLanguage(String language) {
    return 'Phone language: $language';
  }

  @override
  String get noLanguagesFound => 'No languages found';

  @override
  String get save => 'Save';

  @override
  String get langNameEn => 'English';

  @override
  String get langNameEs => 'Spanish';

  @override
  String get langNamePt => 'Portuguese';

  @override
  String get langNameFr => 'French';

  @override
  String get langNameHi => 'Hindi';

  @override
  String get langNameGu => 'Gujarati';

  @override
  String get langNameJa => 'Japanese';

  @override
  String get langNameDe => 'German';

  @override
  String get langNameRu => 'Russian';

  @override
  String get nextAlarm => 'Next alarm';

  @override
  String get snooze => 'Snooze';

  @override
  String get stop => 'Stop';

  @override
  String ringsIn(int h, int m) {
    return 'Rings in $h h $m min';
  }

  @override
  String snoozeFor(int minutes) {
    return 'Snooze $minutes min';
  }

  @override
  String get defaultAlarmLabel => 'Wake up';

  @override
  String get timeAm => 'AM';

  @override
  String get timePm => 'PM';

  @override
  String get clock24Suffix => '';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yesterday => 'Yesterday';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
    );
    return '$_temp0';
  }

  @override
  String get killWarningTitle => 'It\'s Time was closed';

  @override
  String get killWarningBody =>
      'Open the app again so your alarms ring on time.';

  @override
  String get alarmNotifBody => 'Tap to stop or snooze';

  @override
  String get reminderNotifTitle => 'Reminder';

  @override
  String get markDone => 'Mark done';

  @override
  String get planYourDay => 'Plan your day';

  @override
  String get locationAlarms => 'Location alarms';

  @override
  String get goals => 'Goals';

  @override
  String get editProfile => 'Edit profile';

  @override
  String editProfileFor(String name) {
    return 'Edit profile, $name';
  }

  @override
  String get closeMenu => 'Close menu';

  @override
  String get newNote => 'New note';

  @override
  String get searchNotes => 'Search notes';

  @override
  String get filterAll => 'All';

  @override
  String get pinned => 'Pinned';

  @override
  String get noNotesYet => 'No notes yet';

  @override
  String get noNotesBody => 'Jot down lists, ideas and plans.';

  @override
  String noNotesMatch(String query) {
    return 'No notes match \"$query\"';
  }

  @override
  String get noPinnedNotes => 'No pinned notes. Long-press a note to pin it.';

  @override
  String get note => 'Note';

  @override
  String get pin => 'Pin';

  @override
  String get unpin => 'Unpin';

  @override
  String get deleteNote => 'Delete note';

  @override
  String get noteDeleted => 'Note deleted';

  @override
  String get undo => 'Undo';

  @override
  String get titleHint => 'Title';

  @override
  String get startTyping => 'Start typing';

  @override
  String editedToday(String time) {
    return 'Edited today, $time';
  }

  @override
  String editedYesterday(String time) {
    return 'Edited yesterday, $time';
  }

  @override
  String editedOn(String date, String time) {
    return 'Edited $date, $time';
  }

  @override
  String get savedAutomatically => 'Saved automatically';

  @override
  String get saving => 'Saving…';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorPlain => 'Plain';

  @override
  String get delete => 'Delete';

  @override
  String get dirN => 'North';

  @override
  String get dirNE => 'North-east';

  @override
  String get dirE => 'East';

  @override
  String get dirSE => 'South-east';

  @override
  String get dirS => 'South';

  @override
  String get dirSW => 'South-west';

  @override
  String get dirW => 'West';

  @override
  String get dirNW => 'North-west';

  @override
  String compassDialLabel(String direction, int degrees) {
    return 'Compass dial pointing $direction, $degrees degrees';
  }

  @override
  String get location => 'Location';

  @override
  String get accuracy => 'Accuracy';

  @override
  String get accuracyHigh => 'High';

  @override
  String get accuracyMedium => 'Medium';

  @override
  String get accuracyLow => 'Low';

  @override
  String get allowLocation => 'Allow location';

  @override
  String get compassTip =>
      'Hold your phone flat. Move it in a figure-eight to calibrate.';

  @override
  String get noCompassTitle => 'No compass on this phone';

  @override
  String get noCompassBody =>
      'This phone doesn\'t have the sensor the compass needs.';

  @override
  String get readyWhenYouAre => 'Ready when you are';

  @override
  String lapCurrent(int n, String time) {
    return 'Lap $n · $time';
  }

  @override
  String lapN(int n) {
    return 'Lap $n';
  }

  @override
  String get lap => 'Lap';

  @override
  String get start => 'Start';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get reset => 'Reset';

  @override
  String get fastest => 'Fastest';

  @override
  String get slowest => 'Slowest';

  @override
  String get stopwatchTip =>
      'Tap Lap while it runs to record each lap. It keeps counting even if you leave or close the app.';

  @override
  String get stopwatchAtZero => 'Stopwatch at zero';

  @override
  String stopwatchRunningLabel(String time) {
    return 'Stopwatch running, $time';
  }

  @override
  String stopwatchPausedLabel(String time) {
    return 'Stopwatch paused, $time';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String secondsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String get quickAdd => 'Quick add';

  @override
  String get whatToAdd => 'What do you want to add?';

  @override
  String get close => 'Close';

  @override
  String get alarm => 'Alarm';

  @override
  String get alarmSub => 'Ring at a set time';

  @override
  String get reminder => 'Reminder';

  @override
  String get reminderSub => 'A nudge at the right time';

  @override
  String get locationAlarm => 'Location alarm';

  @override
  String get locationAlarmSub => 'Ring when you arrive';

  @override
  String get noteSub => 'Jot something down';

  @override
  String get planner => 'Planner';

  @override
  String upcomingCount(int count) {
    return '$count upcoming';
  }

  @override
  String get tabUpcoming => 'Upcoming';

  @override
  String get tabDone => 'Done';

  @override
  String get overdue => 'Overdue';

  @override
  String get later => 'Later';

  @override
  String dayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get repeatDaily => 'Daily';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatOnce => 'Once';

  @override
  String get repeat => 'Repeat';

  @override
  String get noReminders => 'No reminders yet';

  @override
  String get noRemindersBody => 'Add one and we\'ll remind you on time.';

  @override
  String get noDoneReminders => 'Nothing done yet';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get markedDone => 'Marked done';

  @override
  String get markNotDone => 'Mark not done';

  @override
  String get reminderDeleted => 'Reminder deleted';

  @override
  String get newReminder => 'New reminder';

  @override
  String get editReminder => 'Edit reminder';

  @override
  String get reminderWhat => 'What should we remind you about?';

  @override
  String get details => 'Details';

  @override
  String get optional => 'Optional';

  @override
  String get when => 'When';

  @override
  String get pickDate => 'Pick date';

  @override
  String get date => 'Date';

  @override
  String get time => 'Time';

  @override
  String get saveReminder => 'Save reminder';

  @override
  String get deleteReminder => 'Delete reminder';

  @override
  String get timePassed => 'This time has passed. Pick a later time.';

  @override
  String plannerSubtitle(String weekday, int done, int total) {
    return '$weekday · $done of $total done';
  }

  @override
  String timeRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String stepsProgress(int done, int total) {
    return '$done of $total steps';
  }

  @override
  String unscheduledCount(int count) {
    return 'Unscheduled · $count';
  }

  @override
  String get tagHigh => 'High';

  @override
  String get tagGoal => 'Goal';

  @override
  String get newTask => 'New task';

  @override
  String get editTask => 'Edit task';

  @override
  String get addTask => 'Add task';

  @override
  String get taskField => 'Task';

  @override
  String get day => 'Day';

  @override
  String get starts => 'Starts';

  @override
  String get noTime => 'No time';

  @override
  String get setTime => 'Set a time';

  @override
  String durationMin(int minutes) {
    return '$minutes min';
  }

  @override
  String durationH(int hours) {
    return '$hours h';
  }

  @override
  String durationHMin(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get custom => 'Custom';

  @override
  String get duration => 'Duration';

  @override
  String get priority => 'Priority';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String get steps => 'Steps';

  @override
  String get addStep => 'Add a step';

  @override
  String get partOfGoal => 'Part of a goal';

  @override
  String get none => 'None';

  @override
  String get remindMe => 'Remind me';

  @override
  String get remindAtStart => 'At start';

  @override
  String remindBefore(String duration) {
    return '$duration before';
  }

  @override
  String get addToPlanner => 'Add to planner';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get deleteTask => 'Delete task';

  @override
  String get taskDeleted => 'Task deleted';

  @override
  String taskStartsAt(String time) {
    return 'Starts at $time';
  }

  @override
  String get nothingPlanned => 'Nothing planned for this day';

  @override
  String activeCount(int count) {
    return '$count active';
  }

  @override
  String get addGoal => 'Add goal';

  @override
  String get thisWeek => 'This week';

  @override
  String doneOfPlanned(int done, int planned) {
    return '$done of $planned';
  }

  @override
  String get checkInsDone => 'check-ins done';

  @override
  String get noGoals => 'No goals yet';

  @override
  String get noGoalsBody => 'Pick one small thing to do every day.';

  @override
  String streakDays(int count) {
    return '$count-day streak';
  }

  @override
  String moreThisWeek(int count) {
    return '$count more to hit this week';
  }

  @override
  String get weekTargetMet => 'Done for this week';

  @override
  String everyDayLinked(String alarm) {
    return 'Every day · linked to your $alarm alarm';
  }

  @override
  String get everyDayLinkedAny => 'Every day · linked to an alarm';

  @override
  String todayCountOf(int value, int target, String unit) {
    return 'Today · $value of $target $unit';
  }

  @override
  String get daysDaily => 'Daily';

  @override
  String get daysWeekdays => 'Weekdays';

  @override
  String daysPerWeek(int count) {
    return '$count days a week';
  }

  @override
  String reminderAt(String time) {
    return 'reminder at $time';
  }

  @override
  String weeklyDone(int target, int done) {
    return '$target days a week · $done done';
  }

  @override
  String addOne(String unit) {
    return '1 $unit';
  }

  @override
  String get newGoal => 'New goal';

  @override
  String get editGoal => 'Edit goal';

  @override
  String get whatsYourGoal => 'What\'s your goal?';

  @override
  String get goalType => 'Type';

  @override
  String get dailyHabit => 'Daily habit';

  @override
  String get weeklyTarget => 'Weekly target';

  @override
  String get oneTime => 'One time';

  @override
  String get whichDays => 'Which days';

  @override
  String get timesAWeek => 'Times a week';

  @override
  String get goalIcon => 'Icon';

  @override
  String get off => 'Off';

  @override
  String get trackStreak => 'Track my streak';

  @override
  String get goalReminderInfo =>
      'A daily reminder is added to Reminders for you.';

  @override
  String get saveGoal => 'Save goal';

  @override
  String get deleteGoal => 'Delete goal';

  @override
  String get goalDeleted => 'Goal deleted';

  @override
  String countIt(int target, String unit) {
    return 'Count it · $target $unit';
  }

  @override
  String onDate(String date) {
    return 'On $date';
  }

  @override
  String get completed => 'Completed';

  @override
  String get decrease => 'Decrease';

  @override
  String get increase => 'Increase';

  @override
  String onOffCount(int on, int off) {
    return '$on on · $off off';
  }

  @override
  String get addLocationAlarm => 'Add location alarm';

  @override
  String get watchingLocation => 'Watching your location';

  @override
  String get yourPlaces => 'Your places';

  @override
  String distanceAway(String distance) {
    return '$distance away';
  }

  @override
  String rangToday(String time) {
    return 'Rang today, $time';
  }

  @override
  String get locationTip =>
      'Pick a spot on the map, like your bus stop. It rings once when you arrive, then turns itself off.';

  @override
  String get locationAlarmDeleted => 'Location alarm deleted';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get saveLocationAlarm => 'Save location alarm';

  @override
  String get pinnedPlace => 'Pinned place';

  @override
  String get alwaysLocationTitle => 'Ring with the app closed';

  @override
  String get notNow => 'Not now';

  @override
  String get locationDenied =>
      'Location is off for Its Time. Turn it on in Settings to use location alarms.';

  @override
  String locationAlarmAt(String time) {
    return 'Location alarm · $time';
  }

  @override
  String get locationAlarmOnNotif => 'A location alarm is on';

  @override
  String metres(String value) {
    return '$value m';
  }

  @override
  String kilometres(String value) {
    return '$value km';
  }

  @override
  String aboutMinutes(int n) {
    return 'about $n min';
  }

  @override
  String ringsWhenAway(String radius) {
    return 'Rings when you are $radius away. You can relax.';
  }

  @override
  String ringsAtRadius(String radius) {
    return 'Rings at $radius';
  }

  @override
  String get liveOn => 'On';

  @override
  String get openMap => 'Open map';

  @override
  String get stopTracking => 'Stop tracking';

  @override
  String get stopwatchRunning => 'Stopwatch running';

  @override
  String get stopwatchPaused => 'Stopwatch paused';

  @override
  String get turnOffToday => 'Turn off for today';

  @override
  String get everyDay => 'Every day';

  @override
  String get nextAlarmIn => 'Next alarm in';

  @override
  String get noAlarmsOn => 'No alarms on';

  @override
  String get todayOnly => 'Today only';

  @override
  String get alarmSwipeTip => 'Tip: swipe an alarm left to delete it';

  @override
  String get alarmDeleted => 'Alarm deleted';

  @override
  String alarmSetFor(String time, String left) {
    return 'Alarm set for $time, in $left';
  }

  @override
  String get newAlarm => 'New alarm';

  @override
  String get editAlarm => 'Edit alarm';

  @override
  String ringsInText(String left) {
    return 'Rings in $left';
  }

  @override
  String get fieldLabel => 'Label';

  @override
  String get sound => 'Sound';

  @override
  String get vibrate => 'Vibrate';

  @override
  String get previewAlarm => 'Preview alarm';

  @override
  String get defaultSound => 'Default sound';

  @override
  String get alarmSound => 'Alarm sound';

  @override
  String get doneAction => 'Done';

  @override
  String get yourMusicSelected => 'YOUR MUSIC · SELECTED';

  @override
  String get builtInToneSelected => 'BUILT-IN TONE · SELECTED';

  @override
  String fromYourPhone(String length) {
    return 'From your phone · $length';
  }

  @override
  String get fromYourPhonePlain => 'From your phone';

  @override
  String get startFromBestPart => 'Start from the best part';

  @override
  String get volume => 'Volume';

  @override
  String get yourMusic => 'Your music';

  @override
  String get chooseFromMusic => 'Choose from your music';

  @override
  String get musicFormats => 'MP3, M4A, WAV or any song on your phone';

  @override
  String songStartsAt(String length, String start) {
    return '$length · Starts at $start';
  }

  @override
  String songRecentlyUsed(String length) {
    return '$length · Recently used';
  }

  @override
  String get recentlyUsed => 'Recently used';

  @override
  String get builtInTones => 'Built-in tones';

  @override
  String get toneMorningBreeze => 'Morning breeze';

  @override
  String get toneSoftBells => 'Soft bells';

  @override
  String get toneClassicBeep => 'Classic beep';

  @override
  String get toneCalm => 'Calm';

  @override
  String get toneGentle => 'Gentle';

  @override
  String get toneLoud => 'Loud';

  @override
  String get getLouderSlowly => 'Get louder slowly';

  @override
  String get play => 'Play';

  @override
  String get songNotAdded => 'Couldn\'t add that song';

  @override
  String get chooseSong => 'Choose a song';

  @override
  String get searchSongs => 'Search songs';

  @override
  String get noSongsOnPhone => 'No songs on this phone';

  @override
  String get noMatchingSongs => 'No matching songs';

  @override
  String get musicAccessTitle => 'Allow access to your music';

  @override
  String get musicAccessBody =>
      'Pick any song on your phone to wake up to. It stays on this phone.';

  @override
  String get browseFiles => 'Browse files instead';

  @override
  String get unknownArtist => 'Unknown artist';

  @override
  String startPointAt(String time) {
    return 'Start point, $time';
  }

  @override
  String get tapToChangeProfile => 'Tap to change name or picture';

  @override
  String get settingsProfile => 'Profile';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsMore => 'More';

  @override
  String get settingName => 'Name';

  @override
  String get profilePicture => 'Profile picture';

  @override
  String get notificationsSub => 'Reminders, goals and tips';

  @override
  String get reminderAlerts => 'Reminder alerts';

  @override
  String get goalNudges => 'Goal nudges';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeAuto => 'Auto';

  @override
  String get helpAndFeedback => 'Help and feedback';

  @override
  String get rateApp => 'Rate It\'s Time';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String appVersion(String version) {
    return 'It\'s Time · Version $version';
  }

  @override
  String get notifPausedNote =>
      'Reminders and goal nudges are paused. Alarms still ring, because they are set by you.';

  @override
  String get notifOffInPhone => 'Notifications are off in your phone settings';

  @override
  String get yourPicture => 'Your picture';

  @override
  String get changePicture => 'Change picture';

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String nextAlarmWithLabel(String label) {
    return 'Next alarm · $label';
  }

  @override
  String get noAlarmSet => 'No alarm set';

  @override
  String ringsWithin(String radius) {
    return 'Rings within $radius';
  }

  @override
  String get addAPlace => 'Add a place';

  @override
  String get streak => 'Streak';

  @override
  String streakDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String remindersLeft(int count) {
    return '$count left';
  }

  @override
  String get noRemindersShort => 'No reminders';

  @override
  String get tapToAddOne => 'Tap to add one';

  @override
  String get weatherUnavailable => 'Weather unavailable';

  @override
  String get weatherClear => 'Clear';

  @override
  String get weatherPartlyCloudy => 'Partly cloudy';

  @override
  String get weatherCloudy => 'Cloudy';

  @override
  String get weatherFog => 'Foggy';

  @override
  String get weatherDrizzle => 'Drizzle';

  @override
  String get weatherRain => 'Rain';

  @override
  String get weatherSnow => 'Snow';

  @override
  String get weatherStorm => 'Thunderstorm';

  @override
  String get weatherWindy => 'Windy';

  @override
  String weatherLine(String condition, int speed) {
    return '$condition · $speed km/h';
  }

  @override
  String get live => 'Live';

  @override
  String get onTheWayTo => 'On the way to';

  @override
  String ringsAtRelax(String radius) {
    return 'Rings at $radius. You can relax.';
  }

  @override
  String get placeWork => 'Work';

  @override
  String get placeBusStop => 'Bus stop';

  @override
  String get placeStation => 'Station';

  @override
  String get placeOther => 'Other';

  @override
  String get trackingNow => 'Tracking now';

  @override
  String get everyWeekday => 'Every weekday';

  @override
  String reminderNote(String note) {
    return 'Reminder: $note';
  }

  @override
  String rangOnDay(String day, String time) {
    return 'Rang $day, $time';
  }

  @override
  String onArrivalWithin(String radius) {
    return 'On arrival · within $radius';
  }

  @override
  String whenLeaveWithin(String radius) {
    return 'When I leave · within $radius';
  }

  @override
  String get onArrivalWeekdays => 'On arrival · Mon to Fri';

  @override
  String get whenLeaveWeekdays => 'When I leave · Mon to Fri';

  @override
  String get stepFindPlace => 'Find the place';

  @override
  String get stepConfirmAddress => 'Confirm the address';

  @override
  String get stepAlarmDetails => 'Alarm details';

  @override
  String get whereShouldItRing => 'Where should it ring?';

  @override
  String get searchPlaceOrAddress => 'Search a place or address';

  @override
  String get currentLocation => 'Current location';

  @override
  String get useWhereIAm => 'Use where I am';

  @override
  String get pickOnMap => 'Pick on map';

  @override
  String get dropAPin => 'Drop a pin yourself';

  @override
  String get recentPlaces => 'Recent';

  @override
  String get dragMapTip => 'Drag the map to move the pin';

  @override
  String get findingAddress => 'Finding the address…';

  @override
  String get change => 'Change';

  @override
  String get confirmPlace => 'Confirm place';

  @override
  String get placeName => 'Name';

  @override
  String get ringMe => 'Ring me';

  @override
  String get whenIArrive => 'When I arrive';

  @override
  String get whenILeave => 'When I leave';

  @override
  String get withinLabel => 'Within';

  @override
  String get everyTime => 'Every time';

  @override
  String get addANote => 'Add a note';

  @override
  String get editLocationAlarm => 'Edit location alarm';

  @override
  String get deleteLocationAlarmTitle => 'Delete this location alarm?';

  @override
  String get deleteLocationAlarmBody => 'It stops watching this place.';

  @override
  String get locationAlarmSaved => 'Location alarm saved';

  @override
  String get mapType => 'Map type';

  @override
  String get mapStandard => 'Standard';

  @override
  String get mapStandardSub => 'Streets and places';

  @override
  String get mapSatellite => 'Satellite';

  @override
  String get mapSatelliteSub => 'Real photos from above';

  @override
  String get mapTerrain => 'Terrain';

  @override
  String get mapTerrainSub => 'Hills and height lines';

  @override
  String get mapTransit => 'Transit';

  @override
  String get mapTransitSub => 'Bus and train lines';

  @override
  String mapTypeChange(String type) {
    return 'Map type: $type. Change';
  }

  @override
  String get onTheMap => 'On the map';

  @override
  String get showMyPlaces => 'Show my places';

  @override
  String get showMyPlacesSub => 'All your location alarms on the map';

  @override
  String get showRingCircles => 'Show ring circles';

  @override
  String get showRingCirclesSub => 'The distance where each one rings';

  @override
  String get followMe => 'Follow me';

  @override
  String get followMeSub => 'Keep the map centred on you';

  @override
  String get trackingLabel => 'Tracking';

  @override
  String ringsHere(String radius) {
    return 'Rings here · $radius';
  }

  @override
  String get toGo => 'to go';

  @override
  String get aboutLabel => 'about';

  @override
  String get arriveLabel => 'arrive';

  @override
  String minutesShort(int n) {
    return '$n min';
  }

  @override
  String get batterySaverOn =>
      'Battery saver on. We check more often as you get close.';

  @override
  String get ringNow => 'Ring now';

  @override
  String get almostThere => 'You\'re almost there!';

  @override
  String get youveLeft => 'You\'ve left!';

  @override
  String getReadyToGetOff(String distance) {
    return '$distance away · get ready to get off';
  }

  @override
  String get dontForgetAnything => 'Don\'t forget anything';

  @override
  String remindAtRadius(String radius) {
    return 'Remind at $radius';
  }

  @override
  String get imHereStopAlarm => 'I\'m here, stop alarm';

  @override
  String get noPlacesFoundHint => 'No places found. Try a nearby landmark.';

  @override
  String get cantSearchNow => 'Can\'t search right now. Check your connection.';

  @override
  String get retry => 'Retry';

  @override
  String get clearSearch => 'Clear';

  @override
  String get needsLocationAccess => 'Needs location access';

  @override
  String get backgroundLocationBody =>
      'To ring when you arrive, It\'s Time needs your location in the background. We never store or share where you go.';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String get couldNotSave => 'Couldn\'t save. Please try again.';

  @override
  String get settingsBackupSupport => 'Backup & support';

  @override
  String get cloudBackup => 'Cloud backup';

  @override
  String get cloudBackupSub => 'Alarms, reminders and notes kept safe online';

  @override
  String get supportId => 'Support ID';

  @override
  String get supportIdCopied =>
      'Support ID copied. Share it when you contact us.';

  @override
  String get cloudBackupOffTitle => 'Turn off cloud backup?';

  @override
  String get cloudBackupOffBody =>
      'Your online copy will be deleted. Everything stays on this phone.';

  @override
  String get turnOff => 'Turn off';

  @override
  String get cloudBackupOffFailed =>
      'Couldn\'t turn off backup. Check your connection and try again.';
}
