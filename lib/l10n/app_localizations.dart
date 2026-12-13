import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('gu'),
    Locale('hi'),
    Locale('ja'),
    Locale('pt'),
    Locale('ru'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'It\'s Time'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Alarms that know where you are'**
  String get tagline;

  /// No description provided for @chooseLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get chooseLanguageTitle;

  /// No description provided for @chooseLanguageBody.
  ///
  /// In en, this message translates to:
  /// **'We picked your phone\'s language. You can change it any time from the menu.'**
  String get chooseLanguageBody;

  /// No description provided for @searchLanguages.
  ///
  /// In en, this message translates to:
  /// **'Search languages'**
  String get searchLanguages;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @onb1Title.
  ///
  /// In en, this message translates to:
  /// **'Wake up right on time'**
  String get onb1Title;

  /// No description provided for @onb1Body.
  ///
  /// In en, this message translates to:
  /// **'Set alarms in seconds, choose repeat days, and snooze with one tap.'**
  String get onb1Body;

  /// No description provided for @onb2Title.
  ///
  /// In en, this message translates to:
  /// **'Never miss your stop'**
  String get onb2Title;

  /// No description provided for @onb2Body.
  ///
  /// In en, this message translates to:
  /// **'Choose a place on the map. We\'ll ring when you get close, so you can relax on the way.'**
  String get onb2Body;

  /// No description provided for @onb3Title.
  ///
  /// In en, this message translates to:
  /// **'Remember what matters'**
  String get onb3Title;

  /// No description provided for @onb3Body.
  ///
  /// In en, this message translates to:
  /// **'Reminders, notes, a compass and a stopwatch. Everything for your day in one place.'**
  String get onb3Body;

  /// No description provided for @letsStart.
  ///
  /// In en, this message translates to:
  /// **'Let\'s start'**
  String get letsStart;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String stepOf(int current, int total);

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @stepLabel.
  ///
  /// In en, this message translates to:
  /// **'STEP {n} OF {total}'**
  String stepLabel(int n, int total);

  /// No description provided for @nameTitle.
  ///
  /// In en, this message translates to:
  /// **'What should we call you?'**
  String get nameTitle;

  /// No description provided for @nameBody.
  ///
  /// In en, this message translates to:
  /// **'We use it to greet you on Home. You can change it any time.'**
  String get nameBody;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @nameCounter.
  ///
  /// In en, this message translates to:
  /// **'{count}/24'**
  String nameCounter(int count);

  /// No description provided for @namePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Stays on your phone. No account, phone number or email needed.'**
  String get namePrivacy;

  /// No description provided for @previewOnHome.
  ///
  /// In en, this message translates to:
  /// **'Preview on Home'**
  String get previewOnHome;

  /// No description provided for @avatarTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your wake-up buddy'**
  String get avatarTitle;

  /// No description provided for @avatarBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a buddy or add your own photo. You can change it any time.'**
  String get avatarBody;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addPhoto;

  /// No description provided for @photoPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your photo stays on this phone.'**
  String get photoPrivacy;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @takePhotoSub.
  ///
  /// In en, this message translates to:
  /// **'Use the camera'**
  String get takePhotoSub;

  /// No description provided for @chooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseGallery;

  /// No description provided for @chooseGallerySub.
  ///
  /// In en, this message translates to:
  /// **'Pick a photo you already have'**
  String get chooseGallerySub;

  /// No description provided for @removePicture.
  ///
  /// In en, this message translates to:
  /// **'Remove picture'**
  String get removePicture;

  /// No description provided for @removePictureSub.
  ///
  /// In en, this message translates to:
  /// **'Go back to your initial'**
  String get removePictureSub;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @buddyOwl.
  ///
  /// In en, this message translates to:
  /// **'Owl'**
  String get buddyOwl;

  /// No description provided for @buddyRooster.
  ///
  /// In en, this message translates to:
  /// **'Rooster'**
  String get buddyRooster;

  /// No description provided for @buddyCat.
  ///
  /// In en, this message translates to:
  /// **'Cat'**
  String get buddyCat;

  /// No description provided for @buddyDog.
  ///
  /// In en, this message translates to:
  /// **'Dog'**
  String get buddyDog;

  /// No description provided for @buddyFox.
  ///
  /// In en, this message translates to:
  /// **'Fox'**
  String get buddyFox;

  /// No description provided for @buddyPanda.
  ///
  /// In en, this message translates to:
  /// **'Panda'**
  String get buddyPanda;

  /// No description provided for @buddyBunny.
  ///
  /// In en, this message translates to:
  /// **'Bunny'**
  String get buddyBunny;

  /// No description provided for @buddyPenguin.
  ///
  /// In en, this message translates to:
  /// **'Penguin'**
  String get buddyPenguin;

  /// No description provided for @buddyLion.
  ///
  /// In en, this message translates to:
  /// **'Lion'**
  String get buddyLion;

  /// No description provided for @buddyFrog.
  ///
  /// In en, this message translates to:
  /// **'Frog'**
  String get buddyFrog;

  /// No description provided for @buddyKoala.
  ///
  /// In en, this message translates to:
  /// **'Koala'**
  String get buddyKoala;

  /// No description provided for @permTitle.
  ///
  /// In en, this message translates to:
  /// **'Two quick permissions'**
  String get permTitle;

  /// No description provided for @permBody.
  ///
  /// In en, this message translates to:
  /// **'So your alarms can ring and wake the screen. You can change these any time in Settings.'**
  String get permBody;

  /// No description provided for @permNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get permNotifTitle;

  /// No description provided for @permNotifBody.
  ///
  /// In en, this message translates to:
  /// **'Needed for alarms and reminders to ring and show on the lock screen.'**
  String get permNotifBody;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @permLocTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get permLocTitle;

  /// No description provided for @permLocBody.
  ///
  /// In en, this message translates to:
  /// **'Only used for location alarms, and only while one is turned on.'**
  String get permLocBody;

  /// No description provided for @allowWhileInUse.
  ///
  /// In en, this message translates to:
  /// **'Allow while in use'**
  String get allowWhileInUse;

  /// No description provided for @doLater.
  ///
  /// In en, this message translates to:
  /// **'I\'ll do this later'**
  String get doLater;

  /// No description provided for @allowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get allowed;

  /// No description provided for @photoPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission is off. Turn it on in Settings to add a photo.'**
  String get photoPermissionDenied;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// No description provided for @greetingWithName.
  ///
  /// In en, this message translates to:
  /// **'{greeting}, {name}'**
  String greetingWithName(String greeting, String name);

  /// No description provided for @stepsDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String stepsDone(int done, int total);

  /// No description provided for @gsLocationSub.
  ///
  /// In en, this message translates to:
  /// **'Ring when you reach your stop'**
  String get gsLocationSub;

  /// No description provided for @tools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get tools;

  /// No description provided for @compass.
  ///
  /// In en, this message translates to:
  /// **'Compass'**
  String get compass;

  /// No description provided for @stopwatch.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch'**
  String get stopwatch;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @alarms.
  ///
  /// In en, this message translates to:
  /// **'Alarms'**
  String get alarms;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @addAlarm.
  ///
  /// In en, this message translates to:
  /// **'Add alarm'**
  String get addAlarm;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @drawerSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get drawerSettings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get appLanguage;

  /// No description provided for @phoneLanguage.
  ///
  /// In en, this message translates to:
  /// **'Phone language: {language}'**
  String phoneLanguage(String language);

  /// No description provided for @noLanguagesFound.
  ///
  /// In en, this message translates to:
  /// **'No languages found'**
  String get noLanguagesFound;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @langNameEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langNameEn;

  /// No description provided for @langNameEs.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get langNameEs;

  /// No description provided for @langNamePt.
  ///
  /// In en, this message translates to:
  /// **'Portuguese'**
  String get langNamePt;

  /// No description provided for @langNameFr.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get langNameFr;

  /// No description provided for @langNameHi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get langNameHi;

  /// No description provided for @langNameGu.
  ///
  /// In en, this message translates to:
  /// **'Gujarati'**
  String get langNameGu;

  /// No description provided for @langNameJa.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get langNameJa;

  /// No description provided for @langNameDe.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get langNameDe;

  /// No description provided for @langNameRu.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get langNameRu;

  /// No description provided for @nextAlarm.
  ///
  /// In en, this message translates to:
  /// **'Next alarm'**
  String get nextAlarm;

  /// No description provided for @snooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get snooze;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @ringsIn.
  ///
  /// In en, this message translates to:
  /// **'Rings in {h} h {m} min'**
  String ringsIn(int h, int m);

  /// No description provided for @snoozeFor.
  ///
  /// In en, this message translates to:
  /// **'Snooze {minutes} min'**
  String snoozeFor(int minutes);

  /// No description provided for @defaultAlarmLabel.
  ///
  /// In en, this message translates to:
  /// **'Wake up'**
  String get defaultAlarmLabel;

  /// No description provided for @timeAm.
  ///
  /// In en, this message translates to:
  /// **'AM'**
  String get timeAm;

  /// No description provided for @timePm.
  ///
  /// In en, this message translates to:
  /// **'PM'**
  String get timePm;

  /// No description provided for @clock24Suffix.
  ///
  /// In en, this message translates to:
  /// **''**
  String get clock24Suffix;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @notesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note} other{{count} notes}}'**
  String notesCount(int count);

  /// No description provided for @killWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'It\'s Time was closed'**
  String get killWarningTitle;

  /// No description provided for @killWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app again so your alarms ring on time.'**
  String get killWarningBody;

  /// No description provided for @alarmNotifBody.
  ///
  /// In en, this message translates to:
  /// **'Tap to stop or snooze'**
  String get alarmNotifBody;

  /// No description provided for @reminderNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminderNotifTitle;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get markDone;

  /// No description provided for @planYourDay.
  ///
  /// In en, this message translates to:
  /// **'Plan your day'**
  String get planYourDay;

  /// No description provided for @locationAlarms.
  ///
  /// In en, this message translates to:
  /// **'Location alarms'**
  String get locationAlarms;

  /// No description provided for @goals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goals;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @editProfileFor.
  ///
  /// In en, this message translates to:
  /// **'Edit profile, {name}'**
  String editProfileFor(String name);

  /// No description provided for @closeMenu.
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get closeMenu;

  /// No description provided for @newNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get newNote;

  /// No description provided for @searchNotes.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get searchNotes;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @pinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinned;

  /// No description provided for @noNotesYet.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get noNotesYet;

  /// No description provided for @noNotesBody.
  ///
  /// In en, this message translates to:
  /// **'Jot down lists, ideas and plans.'**
  String get noNotesBody;

  /// No description provided for @noNotesMatch.
  ///
  /// In en, this message translates to:
  /// **'No notes match \"{query}\"'**
  String noNotesMatch(String query);

  /// No description provided for @noPinnedNotes.
  ///
  /// In en, this message translates to:
  /// **'No pinned notes. Long-press a note to pin it.'**
  String get noPinnedNotes;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get pin;

  /// No description provided for @unpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpin;

  /// No description provided for @deleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get deleteNote;

  /// No description provided for @noteDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get noteDeleted;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @titleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleHint;

  /// No description provided for @startTyping.
  ///
  /// In en, this message translates to:
  /// **'Start typing'**
  String get startTyping;

  /// No description provided for @editedToday.
  ///
  /// In en, this message translates to:
  /// **'Edited today, {time}'**
  String editedToday(String time);

  /// No description provided for @editedYesterday.
  ///
  /// In en, this message translates to:
  /// **'Edited yesterday, {time}'**
  String editedYesterday(String time);

  /// No description provided for @editedOn.
  ///
  /// In en, this message translates to:
  /// **'Edited {date}, {time}'**
  String editedOn(String date, String time);

  /// No description provided for @savedAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Saved automatically'**
  String get savedAutomatically;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @colorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorBlue;

  /// No description provided for @colorPlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get colorPlain;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @dirN.
  ///
  /// In en, this message translates to:
  /// **'North'**
  String get dirN;

  /// No description provided for @dirNE.
  ///
  /// In en, this message translates to:
  /// **'North-east'**
  String get dirNE;

  /// No description provided for @dirE.
  ///
  /// In en, this message translates to:
  /// **'East'**
  String get dirE;

  /// No description provided for @dirSE.
  ///
  /// In en, this message translates to:
  /// **'South-east'**
  String get dirSE;

  /// No description provided for @dirS.
  ///
  /// In en, this message translates to:
  /// **'South'**
  String get dirS;

  /// No description provided for @dirSW.
  ///
  /// In en, this message translates to:
  /// **'South-west'**
  String get dirSW;

  /// No description provided for @dirW.
  ///
  /// In en, this message translates to:
  /// **'West'**
  String get dirW;

  /// No description provided for @dirNW.
  ///
  /// In en, this message translates to:
  /// **'North-west'**
  String get dirNW;

  /// No description provided for @compassDialLabel.
  ///
  /// In en, this message translates to:
  /// **'Compass dial pointing {direction}, {degrees} degrees'**
  String compassDialLabel(String direction, int degrees);

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @accuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get accuracy;

  /// No description provided for @accuracyHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get accuracyHigh;

  /// No description provided for @accuracyMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get accuracyMedium;

  /// No description provided for @accuracyLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get accuracyLow;

  /// No description provided for @allowLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get allowLocation;

  /// No description provided for @compassTip.
  ///
  /// In en, this message translates to:
  /// **'Hold your phone flat. Move it in a figure-eight to calibrate.'**
  String get compassTip;

  /// No description provided for @noCompassTitle.
  ///
  /// In en, this message translates to:
  /// **'No compass on this phone'**
  String get noCompassTitle;

  /// No description provided for @noCompassBody.
  ///
  /// In en, this message translates to:
  /// **'This phone doesn\'t have the sensor the compass needs.'**
  String get noCompassBody;

  /// No description provided for @readyWhenYouAre.
  ///
  /// In en, this message translates to:
  /// **'Ready when you are'**
  String get readyWhenYouAre;

  /// No description provided for @lapCurrent.
  ///
  /// In en, this message translates to:
  /// **'Lap {n} · {time}'**
  String lapCurrent(int n, String time);

  /// No description provided for @lapN.
  ///
  /// In en, this message translates to:
  /// **'Lap {n}'**
  String lapN(int n);

  /// No description provided for @lap.
  ///
  /// In en, this message translates to:
  /// **'Lap'**
  String get lap;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @fastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get fastest;

  /// No description provided for @slowest.
  ///
  /// In en, this message translates to:
  /// **'Slowest'**
  String get slowest;

  /// No description provided for @stopwatchTip.
  ///
  /// In en, this message translates to:
  /// **'Tap Lap while it runs to record each lap. It keeps counting even if you leave or close the app.'**
  String get stopwatchTip;

  /// No description provided for @stopwatchAtZero.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch at zero'**
  String get stopwatchAtZero;

  /// No description provided for @stopwatchRunningLabel.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch running, {time}'**
  String stopwatchRunningLabel(String time);

  /// No description provided for @stopwatchPausedLabel.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch paused, {time}'**
  String stopwatchPausedLabel(String time);

  /// No description provided for @hoursCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String hoursCount(int count);

  /// No description provided for @minutesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String minutesCount(int count);

  /// No description provided for @secondsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 second} other{{count} seconds}}'**
  String secondsCount(int count);

  /// No description provided for @quickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAdd;

  /// No description provided for @whatToAdd.
  ///
  /// In en, this message translates to:
  /// **'What do you want to add?'**
  String get whatToAdd;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @alarm.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get alarm;

  /// No description provided for @alarmSub.
  ///
  /// In en, this message translates to:
  /// **'Ring at a set time'**
  String get alarmSub;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @reminderSub.
  ///
  /// In en, this message translates to:
  /// **'A nudge at the right time'**
  String get reminderSub;

  /// No description provided for @locationAlarm.
  ///
  /// In en, this message translates to:
  /// **'Location alarm'**
  String get locationAlarm;

  /// No description provided for @locationAlarmSub.
  ///
  /// In en, this message translates to:
  /// **'Ring when you arrive'**
  String get locationAlarmSub;

  /// No description provided for @noteSub.
  ///
  /// In en, this message translates to:
  /// **'Jot something down'**
  String get noteSub;

  /// No description provided for @planner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get planner;

  /// No description provided for @upcomingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} upcoming'**
  String upcomingCount(int count);

  /// No description provided for @tabUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get tabUpcoming;

  /// No description provided for @tabDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tabDone;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @dayTime.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String dayTime(String day, String time);

  /// No description provided for @repeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get repeatWeekly;

  /// No description provided for @repeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get repeatOnce;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders yet'**
  String get noReminders;

  /// No description provided for @noRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Add one and we\'ll remind you on time.'**
  String get noRemindersBody;

  /// No description provided for @noDoneReminders.
  ///
  /// In en, this message translates to:
  /// **'Nothing done yet'**
  String get noDoneReminders;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @markedDone.
  ///
  /// In en, this message translates to:
  /// **'Marked done'**
  String get markedDone;

  /// No description provided for @markNotDone.
  ///
  /// In en, this message translates to:
  /// **'Mark not done'**
  String get markNotDone;

  /// No description provided for @reminderDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reminder deleted'**
  String get reminderDeleted;

  /// No description provided for @newReminder.
  ///
  /// In en, this message translates to:
  /// **'New reminder'**
  String get newReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminder;

  /// No description provided for @reminderWhat.
  ///
  /// In en, this message translates to:
  /// **'What should we remind you about?'**
  String get reminderWhat;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @when.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get when;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get pickDate;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @saveReminder.
  ///
  /// In en, this message translates to:
  /// **'Save reminder'**
  String get saveReminder;

  /// No description provided for @deleteReminder.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder'**
  String get deleteReminder;

  /// No description provided for @timePassed.
  ///
  /// In en, this message translates to:
  /// **'This time has passed. Pick a later time.'**
  String get timePassed;

  /// No description provided for @plannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{weekday} · {done} of {total} done'**
  String plannerSubtitle(String weekday, int done, int total);

  /// No description provided for @timeRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String timeRange(String start, String end);

  /// No description provided for @stepsProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} steps'**
  String stepsProgress(int done, int total);

  /// No description provided for @unscheduledCount.
  ///
  /// In en, this message translates to:
  /// **'Unscheduled · {count}'**
  String unscheduledCount(int count);

  /// No description provided for @tagHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get tagHigh;

  /// No description provided for @tagGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get tagGoal;

  /// No description provided for @newTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get newTask;

  /// No description provided for @editTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get editTask;

  /// No description provided for @addTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get addTask;

  /// No description provided for @taskField.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get taskField;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @starts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get starts;

  /// No description provided for @noTime.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get noTime;

  /// No description provided for @setTime.
  ///
  /// In en, this message translates to:
  /// **'Set a time'**
  String get setTime;

  /// No description provided for @durationMin.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMin(int minutes);

  /// No description provided for @durationH.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationH(int hours);

  /// No description provided for @durationHMin.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHMin(int hours, int minutes);

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// No description provided for @addStep.
  ///
  /// In en, this message translates to:
  /// **'Add a step'**
  String get addStep;

  /// No description provided for @partOfGoal.
  ///
  /// In en, this message translates to:
  /// **'Part of a goal'**
  String get partOfGoal;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @remindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get remindMe;

  /// No description provided for @remindAtStart.
  ///
  /// In en, this message translates to:
  /// **'At start'**
  String get remindAtStart;

  /// No description provided for @remindBefore.
  ///
  /// In en, this message translates to:
  /// **'{duration} before'**
  String remindBefore(String duration);

  /// No description provided for @addToPlanner.
  ///
  /// In en, this message translates to:
  /// **'Add to planner'**
  String get addToPlanner;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @deleteTask.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get deleteTask;

  /// No description provided for @taskDeleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get taskDeleted;

  /// No description provided for @taskStartsAt.
  ///
  /// In en, this message translates to:
  /// **'Starts at {time}'**
  String taskStartsAt(String time);

  /// No description provided for @nothingPlanned.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day'**
  String get nothingPlanned;

  /// No description provided for @activeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String activeCount(int count);

  /// No description provided for @addGoal.
  ///
  /// In en, this message translates to:
  /// **'Add goal'**
  String get addGoal;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeek;

  /// No description provided for @doneOfPlanned.
  ///
  /// In en, this message translates to:
  /// **'{done} of {planned}'**
  String doneOfPlanned(int done, int planned);

  /// No description provided for @checkInsDone.
  ///
  /// In en, this message translates to:
  /// **'check-ins done'**
  String get checkInsDone;

  /// No description provided for @noGoals.
  ///
  /// In en, this message translates to:
  /// **'No goals yet'**
  String get noGoals;

  /// No description provided for @noGoalsBody.
  ///
  /// In en, this message translates to:
  /// **'Pick one small thing to do every day.'**
  String get noGoalsBody;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count}-day streak'**
  String streakDays(int count);

  /// No description provided for @moreThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} more to hit this week'**
  String moreThisWeek(int count);

  /// No description provided for @weekTargetMet.
  ///
  /// In en, this message translates to:
  /// **'Done for this week'**
  String get weekTargetMet;

  /// No description provided for @everyDayLinked.
  ///
  /// In en, this message translates to:
  /// **'Every day · linked to your {alarm} alarm'**
  String everyDayLinked(String alarm);

  /// No description provided for @everyDayLinkedAny.
  ///
  /// In en, this message translates to:
  /// **'Every day · linked to an alarm'**
  String get everyDayLinkedAny;

  /// No description provided for @todayCountOf.
  ///
  /// In en, this message translates to:
  /// **'Today · {value} of {target} {unit}'**
  String todayCountOf(int value, int target, String unit);

  /// No description provided for @daysDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daysDaily;

  /// No description provided for @daysWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get daysWeekdays;

  /// No description provided for @daysPerWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} days a week'**
  String daysPerWeek(int count);

  /// No description provided for @reminderAt.
  ///
  /// In en, this message translates to:
  /// **'reminder at {time}'**
  String reminderAt(String time);

  /// No description provided for @weeklyDone.
  ///
  /// In en, this message translates to:
  /// **'{target} days a week · {done} done'**
  String weeklyDone(int target, int done);

  /// No description provided for @addOne.
  ///
  /// In en, this message translates to:
  /// **'1 {unit}'**
  String addOne(String unit);

  /// No description provided for @newGoal.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get newGoal;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get editGoal;

  /// No description provided for @whatsYourGoal.
  ///
  /// In en, this message translates to:
  /// **'What\'s your goal?'**
  String get whatsYourGoal;

  /// No description provided for @goalType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get goalType;

  /// No description provided for @dailyHabit.
  ///
  /// In en, this message translates to:
  /// **'Daily habit'**
  String get dailyHabit;

  /// No description provided for @weeklyTarget.
  ///
  /// In en, this message translates to:
  /// **'Weekly target'**
  String get weeklyTarget;

  /// No description provided for @oneTime.
  ///
  /// In en, this message translates to:
  /// **'One time'**
  String get oneTime;

  /// No description provided for @whichDays.
  ///
  /// In en, this message translates to:
  /// **'Which days'**
  String get whichDays;

  /// No description provided for @timesAWeek.
  ///
  /// In en, this message translates to:
  /// **'Times a week'**
  String get timesAWeek;

  /// No description provided for @goalIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get goalIcon;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @trackStreak.
  ///
  /// In en, this message translates to:
  /// **'Track my streak'**
  String get trackStreak;

  /// No description provided for @goalReminderInfo.
  ///
  /// In en, this message translates to:
  /// **'A daily reminder is added to Reminders for you.'**
  String get goalReminderInfo;

  /// No description provided for @saveGoal.
  ///
  /// In en, this message translates to:
  /// **'Save goal'**
  String get saveGoal;

  /// No description provided for @deleteGoal.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get deleteGoal;

  /// No description provided for @goalDeleted.
  ///
  /// In en, this message translates to:
  /// **'Goal deleted'**
  String get goalDeleted;

  /// No description provided for @countIt.
  ///
  /// In en, this message translates to:
  /// **'Count it · {target} {unit}'**
  String countIt(int target, String unit);

  /// No description provided for @onDate.
  ///
  /// In en, this message translates to:
  /// **'On {date}'**
  String onDate(String date);

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @onOffCount.
  ///
  /// In en, this message translates to:
  /// **'{on} on · {off} off'**
  String onOffCount(int on, int off);

  /// No description provided for @addLocationAlarm.
  ///
  /// In en, this message translates to:
  /// **'Add location alarm'**
  String get addLocationAlarm;

  /// No description provided for @watchingLocation.
  ///
  /// In en, this message translates to:
  /// **'Watching your location'**
  String get watchingLocation;

  /// No description provided for @yourPlaces.
  ///
  /// In en, this message translates to:
  /// **'Your places'**
  String get yourPlaces;

  /// No description provided for @distanceAway.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String distanceAway(String distance);

  /// No description provided for @rangToday.
  ///
  /// In en, this message translates to:
  /// **'Rang today, {time}'**
  String rangToday(String time);

  /// No description provided for @locationTip.
  ///
  /// In en, this message translates to:
  /// **'Pick a spot on the map, like your bus stop. It rings once when you arrive, then turns itself off.'**
  String get locationTip;

  /// No description provided for @locationAlarmDeleted.
  ///
  /// In en, this message translates to:
  /// **'Location alarm deleted'**
  String get locationAlarmDeleted;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// No description provided for @saveLocationAlarm.
  ///
  /// In en, this message translates to:
  /// **'Save location alarm'**
  String get saveLocationAlarm;

  /// No description provided for @pinnedPlace.
  ///
  /// In en, this message translates to:
  /// **'Pinned place'**
  String get pinnedPlace;

  /// No description provided for @alwaysLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Ring with the app closed'**
  String get alwaysLocationTitle;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location is off for Its Time. Turn it on in Settings to use location alarms.'**
  String get locationDenied;

  /// No description provided for @locationAlarmAt.
  ///
  /// In en, this message translates to:
  /// **'Location alarm · {time}'**
  String locationAlarmAt(String time);

  /// No description provided for @locationAlarmOnNotif.
  ///
  /// In en, this message translates to:
  /// **'A location alarm is on'**
  String get locationAlarmOnNotif;

  /// No description provided for @metres.
  ///
  /// In en, this message translates to:
  /// **'{value} m'**
  String metres(String value);

  /// No description provided for @kilometres.
  ///
  /// In en, this message translates to:
  /// **'{value} km'**
  String kilometres(String value);

  /// No description provided for @aboutMinutes.
  ///
  /// In en, this message translates to:
  /// **'about {n} min'**
  String aboutMinutes(int n);

  /// No description provided for @ringsWhenAway.
  ///
  /// In en, this message translates to:
  /// **'Rings when you are {radius} away. You can relax.'**
  String ringsWhenAway(String radius);

  /// No description provided for @ringsAtRadius.
  ///
  /// In en, this message translates to:
  /// **'Rings at {radius}'**
  String ringsAtRadius(String radius);

  /// No description provided for @liveOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get liveOn;

  /// No description provided for @openMap.
  ///
  /// In en, this message translates to:
  /// **'Open map'**
  String get openMap;

  /// No description provided for @stopTracking.
  ///
  /// In en, this message translates to:
  /// **'Stop tracking'**
  String get stopTracking;

  /// No description provided for @stopwatchRunning.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch running'**
  String get stopwatchRunning;

  /// No description provided for @stopwatchPaused.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch paused'**
  String get stopwatchPaused;

  /// No description provided for @turnOffToday.
  ///
  /// In en, this message translates to:
  /// **'Turn off for today'**
  String get turnOffToday;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @nextAlarmIn.
  ///
  /// In en, this message translates to:
  /// **'Next alarm in'**
  String get nextAlarmIn;

  /// No description provided for @noAlarmsOn.
  ///
  /// In en, this message translates to:
  /// **'No alarms on'**
  String get noAlarmsOn;

  /// No description provided for @todayOnly.
  ///
  /// In en, this message translates to:
  /// **'Today only'**
  String get todayOnly;

  /// No description provided for @alarmSwipeTip.
  ///
  /// In en, this message translates to:
  /// **'Tip: swipe an alarm left to delete it'**
  String get alarmSwipeTip;

  /// No description provided for @alarmDeleted.
  ///
  /// In en, this message translates to:
  /// **'Alarm deleted'**
  String get alarmDeleted;

  /// No description provided for @alarmSetFor.
  ///
  /// In en, this message translates to:
  /// **'Alarm set for {time}, in {left}'**
  String alarmSetFor(String time, String left);

  /// No description provided for @newAlarm.
  ///
  /// In en, this message translates to:
  /// **'New alarm'**
  String get newAlarm;

  /// No description provided for @editAlarm.
  ///
  /// In en, this message translates to:
  /// **'Edit alarm'**
  String get editAlarm;

  /// No description provided for @ringsInText.
  ///
  /// In en, this message translates to:
  /// **'Rings in {left}'**
  String ringsInText(String left);

  /// No description provided for @fieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get fieldLabel;

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @vibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate'**
  String get vibrate;

  /// No description provided for @previewAlarm.
  ///
  /// In en, this message translates to:
  /// **'Preview alarm'**
  String get previewAlarm;

  /// No description provided for @defaultSound.
  ///
  /// In en, this message translates to:
  /// **'Default sound'**
  String get defaultSound;

  /// No description provided for @alarmSound.
  ///
  /// In en, this message translates to:
  /// **'Alarm sound'**
  String get alarmSound;

  /// No description provided for @doneAction.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneAction;

  /// No description provided for @yourMusicSelected.
  ///
  /// In en, this message translates to:
  /// **'YOUR MUSIC · SELECTED'**
  String get yourMusicSelected;

  /// No description provided for @builtInToneSelected.
  ///
  /// In en, this message translates to:
  /// **'BUILT-IN TONE · SELECTED'**
  String get builtInToneSelected;

  /// No description provided for @fromYourPhone.
  ///
  /// In en, this message translates to:
  /// **'From your phone · {length}'**
  String fromYourPhone(String length);

  /// No description provided for @fromYourPhonePlain.
  ///
  /// In en, this message translates to:
  /// **'From your phone'**
  String get fromYourPhonePlain;

  /// No description provided for @startFromBestPart.
  ///
  /// In en, this message translates to:
  /// **'Start from the best part'**
  String get startFromBestPart;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @yourMusic.
  ///
  /// In en, this message translates to:
  /// **'Your music'**
  String get yourMusic;

  /// No description provided for @chooseFromMusic.
  ///
  /// In en, this message translates to:
  /// **'Choose from your music'**
  String get chooseFromMusic;

  /// No description provided for @musicFormats.
  ///
  /// In en, this message translates to:
  /// **'MP3, M4A, WAV or any song on your phone'**
  String get musicFormats;

  /// No description provided for @songStartsAt.
  ///
  /// In en, this message translates to:
  /// **'{length} · Starts at {start}'**
  String songStartsAt(String length, String start);

  /// No description provided for @songRecentlyUsed.
  ///
  /// In en, this message translates to:
  /// **'{length} · Recently used'**
  String songRecentlyUsed(String length);

  /// No description provided for @recentlyUsed.
  ///
  /// In en, this message translates to:
  /// **'Recently used'**
  String get recentlyUsed;

  /// No description provided for @builtInTones.
  ///
  /// In en, this message translates to:
  /// **'Built-in tones'**
  String get builtInTones;

  /// No description provided for @toneMorningBreeze.
  ///
  /// In en, this message translates to:
  /// **'Morning breeze'**
  String get toneMorningBreeze;

  /// No description provided for @toneSoftBells.
  ///
  /// In en, this message translates to:
  /// **'Soft bells'**
  String get toneSoftBells;

  /// No description provided for @toneClassicBeep.
  ///
  /// In en, this message translates to:
  /// **'Classic beep'**
  String get toneClassicBeep;

  /// No description provided for @toneCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get toneCalm;

  /// No description provided for @toneGentle.
  ///
  /// In en, this message translates to:
  /// **'Gentle'**
  String get toneGentle;

  /// No description provided for @toneLoud.
  ///
  /// In en, this message translates to:
  /// **'Loud'**
  String get toneLoud;

  /// No description provided for @getLouderSlowly.
  ///
  /// In en, this message translates to:
  /// **'Get louder slowly'**
  String get getLouderSlowly;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @songNotAdded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add that song'**
  String get songNotAdded;

  /// No description provided for @chooseSong.
  ///
  /// In en, this message translates to:
  /// **'Choose a song'**
  String get chooseSong;

  /// No description provided for @searchSongs.
  ///
  /// In en, this message translates to:
  /// **'Search songs'**
  String get searchSongs;

  /// No description provided for @noSongsOnPhone.
  ///
  /// In en, this message translates to:
  /// **'No songs on this phone'**
  String get noSongsOnPhone;

  /// No description provided for @noMatchingSongs.
  ///
  /// In en, this message translates to:
  /// **'No matching songs'**
  String get noMatchingSongs;

  /// No description provided for @musicAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow access to your music'**
  String get musicAccessTitle;

  /// No description provided for @musicAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Pick any song on your phone to wake up to. It stays on this phone.'**
  String get musicAccessBody;

  /// No description provided for @browseFiles.
  ///
  /// In en, this message translates to:
  /// **'Browse files instead'**
  String get browseFiles;

  /// No description provided for @unknownArtist.
  ///
  /// In en, this message translates to:
  /// **'Unknown artist'**
  String get unknownArtist;

  /// No description provided for @startPointAt.
  ///
  /// In en, this message translates to:
  /// **'Start point, {time}'**
  String startPointAt(String time);

  /// No description provided for @tapToChangeProfile.
  ///
  /// In en, this message translates to:
  /// **'Tap to change name or picture'**
  String get tapToChangeProfile;

  /// No description provided for @settingsProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsProfile;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get settingsMore;

  /// No description provided for @settingName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingName;

  /// No description provided for @profilePicture.
  ///
  /// In en, this message translates to:
  /// **'Profile picture'**
  String get profilePicture;

  /// No description provided for @notificationsSub.
  ///
  /// In en, this message translates to:
  /// **'Reminders, goals and tips'**
  String get notificationsSub;

  /// No description provided for @reminderAlerts.
  ///
  /// In en, this message translates to:
  /// **'Reminder alerts'**
  String get reminderAlerts;

  /// No description provided for @goalNudges.
  ///
  /// In en, this message translates to:
  /// **'Goal nudges'**
  String get goalNudges;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get themeAuto;

  /// No description provided for @helpAndFeedback.
  ///
  /// In en, this message translates to:
  /// **'Help and feedback'**
  String get helpAndFeedback;

  /// No description provided for @rateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate It\'s Time'**
  String get rateApp;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'It\'s Time · Version {version}'**
  String appVersion(String version);

  /// No description provided for @notifPausedNote.
  ///
  /// In en, this message translates to:
  /// **'Reminders and goal nudges are paused. Alarms still ring, because they are set by you.'**
  String get notifPausedNote;

  /// No description provided for @notifOffInPhone.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off in your phone settings'**
  String get notifOffInPhone;

  /// No description provided for @yourPicture.
  ///
  /// In en, this message translates to:
  /// **'Your picture'**
  String get yourPicture;

  /// No description provided for @changePicture.
  ///
  /// In en, this message translates to:
  /// **'Change picture'**
  String get changePicture;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChangesTitle;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @nextAlarmWithLabel.
  ///
  /// In en, this message translates to:
  /// **'Next alarm · {label}'**
  String nextAlarmWithLabel(String label);

  /// No description provided for @noAlarmSet.
  ///
  /// In en, this message translates to:
  /// **'No alarm set'**
  String get noAlarmSet;

  /// No description provided for @ringsWithin.
  ///
  /// In en, this message translates to:
  /// **'Rings within {radius}'**
  String ringsWithin(String radius);

  /// No description provided for @addAPlace.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get addAPlace;

  /// No description provided for @streak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get streak;

  /// No description provided for @streakDayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String streakDayCount(int count);

  /// No description provided for @remindersLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String remindersLeft(int count);

  /// No description provided for @noRemindersShort.
  ///
  /// In en, this message translates to:
  /// **'No reminders'**
  String get noRemindersShort;

  /// No description provided for @tapToAddOne.
  ///
  /// In en, this message translates to:
  /// **'Tap to add one'**
  String get tapToAddOne;

  /// No description provided for @weatherUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Weather unavailable'**
  String get weatherUnavailable;

  /// No description provided for @weatherClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get weatherClear;

  /// No description provided for @weatherPartlyCloudy.
  ///
  /// In en, this message translates to:
  /// **'Partly cloudy'**
  String get weatherPartlyCloudy;

  /// No description provided for @weatherCloudy.
  ///
  /// In en, this message translates to:
  /// **'Cloudy'**
  String get weatherCloudy;

  /// No description provided for @weatherFog.
  ///
  /// In en, this message translates to:
  /// **'Foggy'**
  String get weatherFog;

  /// No description provided for @weatherDrizzle.
  ///
  /// In en, this message translates to:
  /// **'Drizzle'**
  String get weatherDrizzle;

  /// No description provided for @weatherRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get weatherRain;

  /// No description provided for @weatherSnow.
  ///
  /// In en, this message translates to:
  /// **'Snow'**
  String get weatherSnow;

  /// No description provided for @weatherStorm.
  ///
  /// In en, this message translates to:
  /// **'Thunderstorm'**
  String get weatherStorm;

  /// No description provided for @weatherWindy.
  ///
  /// In en, this message translates to:
  /// **'Windy'**
  String get weatherWindy;

  /// No description provided for @weatherLine.
  ///
  /// In en, this message translates to:
  /// **'{condition} · {speed} km/h'**
  String weatherLine(String condition, int speed);

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @onTheWayTo.
  ///
  /// In en, this message translates to:
  /// **'On the way to'**
  String get onTheWayTo;

  /// No description provided for @ringsAtRelax.
  ///
  /// In en, this message translates to:
  /// **'Rings at {radius}. You can relax.'**
  String ringsAtRelax(String radius);

  /// No description provided for @placeWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get placeWork;

  /// No description provided for @placeBusStop.
  ///
  /// In en, this message translates to:
  /// **'Bus stop'**
  String get placeBusStop;

  /// No description provided for @placeStation.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get placeStation;

  /// No description provided for @placeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get placeOther;

  /// No description provided for @trackingNow.
  ///
  /// In en, this message translates to:
  /// **'Tracking now'**
  String get trackingNow;

  /// No description provided for @everyWeekday.
  ///
  /// In en, this message translates to:
  /// **'Every weekday'**
  String get everyWeekday;

  /// No description provided for @reminderNote.
  ///
  /// In en, this message translates to:
  /// **'Reminder: {note}'**
  String reminderNote(String note);

  /// No description provided for @rangOnDay.
  ///
  /// In en, this message translates to:
  /// **'Rang {day}, {time}'**
  String rangOnDay(String day, String time);

  /// No description provided for @onArrivalWithin.
  ///
  /// In en, this message translates to:
  /// **'On arrival · within {radius}'**
  String onArrivalWithin(String radius);

  /// No description provided for @whenLeaveWithin.
  ///
  /// In en, this message translates to:
  /// **'When I leave · within {radius}'**
  String whenLeaveWithin(String radius);

  /// No description provided for @onArrivalWeekdays.
  ///
  /// In en, this message translates to:
  /// **'On arrival · Mon to Fri'**
  String get onArrivalWeekdays;

  /// No description provided for @whenLeaveWeekdays.
  ///
  /// In en, this message translates to:
  /// **'When I leave · Mon to Fri'**
  String get whenLeaveWeekdays;

  /// No description provided for @stepFindPlace.
  ///
  /// In en, this message translates to:
  /// **'Find the place'**
  String get stepFindPlace;

  /// No description provided for @stepConfirmAddress.
  ///
  /// In en, this message translates to:
  /// **'Confirm the address'**
  String get stepConfirmAddress;

  /// No description provided for @stepAlarmDetails.
  ///
  /// In en, this message translates to:
  /// **'Alarm details'**
  String get stepAlarmDetails;

  /// No description provided for @whereShouldItRing.
  ///
  /// In en, this message translates to:
  /// **'Where should it ring?'**
  String get whereShouldItRing;

  /// No description provided for @searchPlaceOrAddress.
  ///
  /// In en, this message translates to:
  /// **'Search a place or address'**
  String get searchPlaceOrAddress;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get currentLocation;

  /// No description provided for @useWhereIAm.
  ///
  /// In en, this message translates to:
  /// **'Use where I am'**
  String get useWhereIAm;

  /// No description provided for @pickOnMap.
  ///
  /// In en, this message translates to:
  /// **'Pick on map'**
  String get pickOnMap;

  /// No description provided for @dropAPin.
  ///
  /// In en, this message translates to:
  /// **'Drop a pin yourself'**
  String get dropAPin;

  /// No description provided for @recentPlaces.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentPlaces;

  /// No description provided for @dragMapTip.
  ///
  /// In en, this message translates to:
  /// **'Drag the map to move the pin'**
  String get dragMapTip;

  /// No description provided for @findingAddress.
  ///
  /// In en, this message translates to:
  /// **'Finding the address…'**
  String get findingAddress;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @confirmPlace.
  ///
  /// In en, this message translates to:
  /// **'Confirm place'**
  String get confirmPlace;

  /// No description provided for @placeName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get placeName;

  /// No description provided for @ringMe.
  ///
  /// In en, this message translates to:
  /// **'Ring me'**
  String get ringMe;

  /// No description provided for @whenIArrive.
  ///
  /// In en, this message translates to:
  /// **'When I arrive'**
  String get whenIArrive;

  /// No description provided for @whenILeave.
  ///
  /// In en, this message translates to:
  /// **'When I leave'**
  String get whenILeave;

  /// No description provided for @withinLabel.
  ///
  /// In en, this message translates to:
  /// **'Within'**
  String get withinLabel;

  /// No description provided for @everyTime.
  ///
  /// In en, this message translates to:
  /// **'Every time'**
  String get everyTime;

  /// No description provided for @addANote.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get addANote;

  /// No description provided for @editLocationAlarm.
  ///
  /// In en, this message translates to:
  /// **'Edit location alarm'**
  String get editLocationAlarm;

  /// No description provided for @deleteLocationAlarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this location alarm?'**
  String get deleteLocationAlarmTitle;

  /// No description provided for @deleteLocationAlarmBody.
  ///
  /// In en, this message translates to:
  /// **'It stops watching this place.'**
  String get deleteLocationAlarmBody;

  /// No description provided for @locationAlarmSaved.
  ///
  /// In en, this message translates to:
  /// **'Location alarm saved'**
  String get locationAlarmSaved;

  /// No description provided for @mapType.
  ///
  /// In en, this message translates to:
  /// **'Map type'**
  String get mapType;

  /// No description provided for @mapStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get mapStandard;

  /// No description provided for @mapStandardSub.
  ///
  /// In en, this message translates to:
  /// **'Streets and places'**
  String get mapStandardSub;

  /// No description provided for @mapSatellite.
  ///
  /// In en, this message translates to:
  /// **'Satellite'**
  String get mapSatellite;

  /// No description provided for @mapSatelliteSub.
  ///
  /// In en, this message translates to:
  /// **'Real photos from above'**
  String get mapSatelliteSub;

  /// No description provided for @mapTerrain.
  ///
  /// In en, this message translates to:
  /// **'Terrain'**
  String get mapTerrain;

  /// No description provided for @mapTerrainSub.
  ///
  /// In en, this message translates to:
  /// **'Hills and height lines'**
  String get mapTerrainSub;

  /// No description provided for @mapTransit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get mapTransit;

  /// No description provided for @mapTransitSub.
  ///
  /// In en, this message translates to:
  /// **'Bus and train lines'**
  String get mapTransitSub;

  /// No description provided for @mapTypeChange.
  ///
  /// In en, this message translates to:
  /// **'Map type: {type}. Change'**
  String mapTypeChange(String type);

  /// No description provided for @onTheMap.
  ///
  /// In en, this message translates to:
  /// **'On the map'**
  String get onTheMap;

  /// No description provided for @showMyPlaces.
  ///
  /// In en, this message translates to:
  /// **'Show my places'**
  String get showMyPlaces;

  /// No description provided for @showMyPlacesSub.
  ///
  /// In en, this message translates to:
  /// **'All your location alarms on the map'**
  String get showMyPlacesSub;

  /// No description provided for @showRingCircles.
  ///
  /// In en, this message translates to:
  /// **'Show ring circles'**
  String get showRingCircles;

  /// No description provided for @showRingCirclesSub.
  ///
  /// In en, this message translates to:
  /// **'The distance where each one rings'**
  String get showRingCirclesSub;

  /// No description provided for @followMe.
  ///
  /// In en, this message translates to:
  /// **'Follow me'**
  String get followMe;

  /// No description provided for @followMeSub.
  ///
  /// In en, this message translates to:
  /// **'Keep the map centred on you'**
  String get followMeSub;

  /// No description provided for @trackingLabel.
  ///
  /// In en, this message translates to:
  /// **'Tracking'**
  String get trackingLabel;

  /// No description provided for @ringsHere.
  ///
  /// In en, this message translates to:
  /// **'Rings here · {radius}'**
  String ringsHere(String radius);

  /// No description provided for @toGo.
  ///
  /// In en, this message translates to:
  /// **'to go'**
  String get toGo;

  /// No description provided for @aboutLabel.
  ///
  /// In en, this message translates to:
  /// **'about'**
  String get aboutLabel;

  /// No description provided for @arriveLabel.
  ///
  /// In en, this message translates to:
  /// **'arrive'**
  String get arriveLabel;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String minutesShort(int n);

  /// No description provided for @batterySaverOn.
  ///
  /// In en, this message translates to:
  /// **'Battery saver on. We check more often as you get close.'**
  String get batterySaverOn;

  /// No description provided for @ringNow.
  ///
  /// In en, this message translates to:
  /// **'Ring now'**
  String get ringNow;

  /// No description provided for @almostThere.
  ///
  /// In en, this message translates to:
  /// **'You\'re almost there!'**
  String get almostThere;

  /// No description provided for @youveLeft.
  ///
  /// In en, this message translates to:
  /// **'You\'ve left!'**
  String get youveLeft;

  /// No description provided for @getReadyToGetOff.
  ///
  /// In en, this message translates to:
  /// **'{distance} away · get ready to get off'**
  String getReadyToGetOff(String distance);

  /// No description provided for @dontForgetAnything.
  ///
  /// In en, this message translates to:
  /// **'Don\'t forget anything'**
  String get dontForgetAnything;

  /// No description provided for @remindAtRadius.
  ///
  /// In en, this message translates to:
  /// **'Remind at {radius}'**
  String remindAtRadius(String radius);

  /// No description provided for @imHereStopAlarm.
  ///
  /// In en, this message translates to:
  /// **'I\'m here, stop alarm'**
  String get imHereStopAlarm;

  /// No description provided for @noPlacesFoundHint.
  ///
  /// In en, this message translates to:
  /// **'No places found. Try a nearby landmark.'**
  String get noPlacesFoundHint;

  /// No description provided for @cantSearchNow.
  ///
  /// In en, this message translates to:
  /// **'Can\'t search right now. Check your connection.'**
  String get cantSearchNow;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSearch;

  /// No description provided for @needsLocationAccess.
  ///
  /// In en, this message translates to:
  /// **'Needs location access'**
  String get needsLocationAccess;

  /// No description provided for @backgroundLocationBody.
  ///
  /// In en, this message translates to:
  /// **'To ring when you arrive, It\'s Time needs your location in the background. We never store or share where you go.'**
  String get backgroundLocationBody;

  /// No description provided for @resultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String resultsCount(int count);

  /// No description provided for @couldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Please try again.'**
  String get couldNotSave;

  /// No description provided for @settingsBackupSupport.
  ///
  /// In en, this message translates to:
  /// **'Backup & support'**
  String get settingsBackupSupport;

  /// No description provided for @cloudBackup.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup'**
  String get cloudBackup;

  /// No description provided for @cloudBackupSub.
  ///
  /// In en, this message translates to:
  /// **'Alarms, reminders and notes kept safe online'**
  String get cloudBackupSub;

  /// No description provided for @supportId.
  ///
  /// In en, this message translates to:
  /// **'Support ID'**
  String get supportId;

  /// No description provided for @supportIdCopied.
  ///
  /// In en, this message translates to:
  /// **'Support ID copied. Share it when you contact us.'**
  String get supportIdCopied;

  /// No description provided for @cloudBackupOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off cloud backup?'**
  String get cloudBackupOffTitle;

  /// No description provided for @cloudBackupOffBody.
  ///
  /// In en, this message translates to:
  /// **'Your online copy will be deleted. Everything stays on this phone.'**
  String get cloudBackupOffBody;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @cloudBackupOffFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t turn off backup. Check your connection and try again.'**
  String get cloudBackupOffFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'gu',
    'hi',
    'ja',
    'pt',
    'ru',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
    case 'ja':
      return AppLocalizationsJa();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
