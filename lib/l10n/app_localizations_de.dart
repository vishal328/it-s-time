// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'It\'s Time';

  @override
  String get tagline => 'Wecker, die wissen, wo du bist';

  @override
  String get chooseLanguageTitle => 'Wähle deine Sprache';

  @override
  String get chooseLanguageBody =>
      'Wir haben die Sprache deines Telefons gewählt. Du kannst sie jederzeit im Menü ändern.';

  @override
  String get searchLanguages => 'Sprachen suchen';

  @override
  String get continueLabel => 'Weiter';

  @override
  String get onb1Title => 'Pünktlich aufwachen';

  @override
  String get onb1Body =>
      'Stelle Wecker in Sekunden, wähle Wiederholungstage und schlummere mit einem Tippen.';

  @override
  String get onb2Title => 'Verpasse nie deine Haltestelle';

  @override
  String get onb2Body =>
      'Wähle einen Ort auf der Karte. Wir klingeln, wenn du in der Nähe bist, damit du unterwegs entspannen kannst.';

  @override
  String get onb3Title => 'Behalte, was zählt';

  @override
  String get onb3Body =>
      'Erinnerungen, Notizen, ein Kompass und eine Stoppuhr. Alles für deinen Tag an einem Ort.';

  @override
  String get letsStart => 'Los geht\'s';

  @override
  String stepOf(int current, int total) {
    return '$current von $total';
  }

  @override
  String get skip => 'Überspringen';

  @override
  String get back => 'Zurück';

  @override
  String stepLabel(int n, int total) {
    return 'SCHRITT $n VON $total';
  }

  @override
  String get nameTitle => 'Wie sollen wir dich nennen?';

  @override
  String get nameBody =>
      'Damit begrüßen wir dich auf der Startseite. Du kannst es jederzeit ändern.';

  @override
  String get yourName => 'Dein Name';

  @override
  String nameCounter(int count) {
    return '$count/24';
  }

  @override
  String get namePrivacy =>
      'Bleibt auf deinem Telefon. Kein Konto, keine Telefonnummer, keine E-Mail nötig.';

  @override
  String get previewOnHome => 'Vorschau auf der Startseite';

  @override
  String get avatarTitle => 'Wähle deinen Weck-Buddy';

  @override
  String get avatarBody =>
      'Wähle einen Buddy oder füge dein eigenes Foto hinzu. Du kannst es jederzeit ändern.';

  @override
  String get photo => 'Foto';

  @override
  String get addPhoto => 'Foto hinzufügen';

  @override
  String get photoPrivacy => 'Dein Foto bleibt auf diesem Telefon.';

  @override
  String get takePhoto => 'Foto aufnehmen';

  @override
  String get takePhotoSub => 'Kamera verwenden';

  @override
  String get chooseGallery => 'Aus Galerie wählen';

  @override
  String get chooseGallerySub => 'Wähle ein vorhandenes Foto';

  @override
  String get removePicture => 'Bild entfernen';

  @override
  String get removePictureSub => 'Zurück zu deinem Initial';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get buddyOwl => 'Eule';

  @override
  String get buddyRooster => 'Hahn';

  @override
  String get buddyCat => 'Katze';

  @override
  String get buddyDog => 'Hund';

  @override
  String get buddyFox => 'Fuchs';

  @override
  String get buddyPanda => 'Panda';

  @override
  String get buddyBunny => 'Hase';

  @override
  String get buddyPenguin => 'Pinguin';

  @override
  String get buddyLion => 'Löwe';

  @override
  String get buddyFrog => 'Frosch';

  @override
  String get buddyKoala => 'Koala';

  @override
  String get permTitle => 'Zwei kurze Berechtigungen';

  @override
  String get permBody =>
      'Damit deine Wecker klingeln und den Bildschirm einschalten. Du kannst das jederzeit in den Einstellungen ändern.';

  @override
  String get permNotifTitle => 'Mitteilungen';

  @override
  String get permNotifBody =>
      'Nötig, damit Wecker und Erinnerungen klingeln und auf dem Sperrbildschirm erscheinen.';

  @override
  String get allow => 'Erlauben';

  @override
  String get permLocTitle => 'Standort';

  @override
  String get permLocBody =>
      'Nur für Standort-Wecker, und nur solange einer eingeschaltet ist.';

  @override
  String get allowWhileInUse => 'Bei Nutzung erlauben';

  @override
  String get doLater => 'Mache ich später';

  @override
  String get allowed => 'Erlaubt';

  @override
  String get photoPermissionDenied =>
      'Berechtigung ist aus. Schalte sie in den Einstellungen ein, um ein Foto hinzuzufügen.';

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get goodMorning => 'Guten Morgen';

  @override
  String get goodAfternoon => 'Guten Tag';

  @override
  String get goodEvening => 'Guten Abend';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String stepsDone(int done, int total) {
    return '$done von $total';
  }

  @override
  String get gsLocationSub => 'Klingelt, wenn du deine Haltestelle erreichst';

  @override
  String get tools => 'Werkzeuge';

  @override
  String get compass => 'Kompass';

  @override
  String get stopwatch => 'Stoppuhr';

  @override
  String get menu => 'Menü';

  @override
  String get home => 'Start';

  @override
  String get alarms => 'Wecker';

  @override
  String get reminders => 'Erinnerungen';

  @override
  String get notes => 'Notizen';

  @override
  String get addAlarm => 'Wecker hinzufügen';

  @override
  String get comingSoon => 'Demnächst';

  @override
  String get drawerSettings => 'Einstellungen';

  @override
  String get language => 'Sprache';

  @override
  String get appLanguage => 'App-Sprache';

  @override
  String phoneLanguage(String language) {
    return 'Telefonsprache: $language';
  }

  @override
  String get noLanguagesFound => 'Keine Sprachen gefunden';

  @override
  String get save => 'Speichern';

  @override
  String get langNameEn => 'Englisch';

  @override
  String get langNameEs => 'Spanisch';

  @override
  String get langNamePt => 'Portugiesisch';

  @override
  String get langNameFr => 'Französisch';

  @override
  String get langNameHi => 'Hindi';

  @override
  String get langNameGu => 'Gujarati';

  @override
  String get langNameJa => 'Japanisch';

  @override
  String get langNameDe => 'Deutsch';

  @override
  String get langNameRu => 'Russisch';

  @override
  String get nextAlarm => 'Nächster Wecker';

  @override
  String get snooze => 'Schlummern';

  @override
  String get stop => 'Stopp';

  @override
  String ringsIn(int h, int m) {
    return 'Klingelt in $h Std. $m Min.';
  }

  @override
  String snoozeFor(int minutes) {
    return '$minutes Min. schlummern';
  }

  @override
  String get defaultAlarmLabel => 'Aufstehen';

  @override
  String get timeAm => 'AM';

  @override
  String get timePm => 'PM';

  @override
  String get clock24Suffix => 'Uhr';

  @override
  String get today => 'Heute';

  @override
  String get tomorrow => 'Morgen';

  @override
  String get yesterday => 'Gestern';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen',
      one: '1 Notiz',
    );
    return '$_temp0';
  }

  @override
  String get killWarningTitle => 'It\'s Time wurde geschlossen';

  @override
  String get killWarningBody =>
      'Öffne die App erneut, damit deine Wecker pünktlich klingeln.';

  @override
  String get alarmNotifBody => 'Tippen zum Stoppen oder Schlummern';

  @override
  String get reminderNotifTitle => 'Erinnerung';

  @override
  String get markDone => 'Erledigt';

  @override
  String get planYourDay => 'Plane deinen Tag';

  @override
  String get locationAlarms => 'Standortwecker';

  @override
  String get goals => 'Ziele';

  @override
  String get editProfile => 'Profil bearbeiten';

  @override
  String editProfileFor(String name) {
    return 'Profil bearbeiten, $name';
  }

  @override
  String get closeMenu => 'Menü schließen';

  @override
  String get newNote => 'Neue Notiz';

  @override
  String get searchNotes => 'Notizen suchen';

  @override
  String get filterAll => 'Alle';

  @override
  String get pinned => 'Angeheftet';

  @override
  String get noNotesYet => 'Noch keine Notizen';

  @override
  String get noNotesBody => 'Notiere Listen, Ideen und Pläne.';

  @override
  String noNotesMatch(String query) {
    return 'Keine Notizen zu „$query“';
  }

  @override
  String get noPinnedNotes =>
      'Keine angehefteten Notizen. Halte eine Notiz gedrückt, um sie anzuheften.';

  @override
  String get note => 'Notiz';

  @override
  String get pin => 'Anheften';

  @override
  String get unpin => 'Loslösen';

  @override
  String get deleteNote => 'Notiz löschen';

  @override
  String get noteDeleted => 'Notiz gelöscht';

  @override
  String get undo => 'Rückgängig';

  @override
  String get titleHint => 'Titel';

  @override
  String get startTyping => 'Schreib los';

  @override
  String editedToday(String time) {
    return 'Heute bearbeitet, $time';
  }

  @override
  String editedYesterday(String time) {
    return 'Gestern bearbeitet, $time';
  }

  @override
  String editedOn(String date, String time) {
    return 'Bearbeitet am $date, $time';
  }

  @override
  String get savedAutomatically => 'Automatisch gespeichert';

  @override
  String get saving => 'Wird gespeichert…';

  @override
  String get colorBlue => 'Blau';

  @override
  String get colorPlain => 'Ohne Farbe';

  @override
  String get delete => 'Löschen';

  @override
  String get dirN => 'Norden';

  @override
  String get dirNE => 'Nordosten';

  @override
  String get dirE => 'Osten';

  @override
  String get dirSE => 'Südosten';

  @override
  String get dirS => 'Süden';

  @override
  String get dirSW => 'Südwesten';

  @override
  String get dirW => 'Westen';

  @override
  String get dirNW => 'Nordwesten';

  @override
  String compassDialLabel(String direction, int degrees) {
    return 'Kompass zeigt nach $direction, $degrees Grad';
  }

  @override
  String get location => 'Standort';

  @override
  String get accuracy => 'Genauigkeit';

  @override
  String get accuracyHigh => 'Hoch';

  @override
  String get accuracyMedium => 'Mittel';

  @override
  String get accuracyLow => 'Niedrig';

  @override
  String get allowLocation => 'Standort erlauben';

  @override
  String get compassTip =>
      'Halte dein Handy flach. Bewege es in einer Acht, um es zu kalibrieren.';

  @override
  String get noCompassTitle => 'Kein Kompass auf diesem Handy';

  @override
  String get noCompassBody =>
      'Diesem Handy fehlt der Sensor, den der Kompass braucht.';

  @override
  String get readyWhenYouAre => 'Bereit, wenn du es bist';

  @override
  String lapCurrent(int n, String time) {
    return 'Runde $n · $time';
  }

  @override
  String lapN(int n) {
    return 'Runde $n';
  }

  @override
  String get lap => 'Runde';

  @override
  String get start => 'Start';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Weiter';

  @override
  String get reset => 'Zurücksetzen';

  @override
  String get fastest => 'Schnellste';

  @override
  String get slowest => 'Langsamste';

  @override
  String get stopwatchTip =>
      'Tippe während der Messung auf Runde, um jede Runde zu speichern. Sie läuft weiter, auch wenn du die App verlässt oder schließt.';

  @override
  String get stopwatchAtZero => 'Stoppuhr auf null';

  @override
  String stopwatchRunningLabel(String time) {
    return 'Stoppuhr läuft, $time';
  }

  @override
  String stopwatchPausedLabel(String time) {
    return 'Stoppuhr pausiert, $time';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stunden',
      one: '1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String secondsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sekunden',
      one: '1 Sekunde',
    );
    return '$_temp0';
  }

  @override
  String get quickAdd => 'Schnell hinzufügen';

  @override
  String get whatToAdd => 'Was möchtest du hinzufügen?';

  @override
  String get close => 'Schließen';

  @override
  String get alarm => 'Wecker';

  @override
  String get alarmSub => 'Klingelt zur festen Zeit';

  @override
  String get reminder => 'Erinnerung';

  @override
  String get reminderSub => 'Ein Hinweis zur richtigen Zeit';

  @override
  String get locationAlarm => 'Standortwecker';

  @override
  String get locationAlarmSub => 'Klingelt bei Ankunft';

  @override
  String get noteSub => 'Schreib etwas auf';

  @override
  String get planner => 'Planer';

  @override
  String upcomingCount(int count) {
    return '$count anstehend';
  }

  @override
  String get tabUpcoming => 'Anstehend';

  @override
  String get tabDone => 'Erledigt';

  @override
  String get overdue => 'Überfällig';

  @override
  String get later => 'Später';

  @override
  String dayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get repeatDaily => 'Täglich';

  @override
  String get repeatWeekly => 'Wöchentlich';

  @override
  String get repeatOnce => 'Einmal';

  @override
  String get repeat => 'Wiederholen';

  @override
  String get noReminders => 'Noch keine Erinnerungen';

  @override
  String get noRemindersBody => 'Füge eine hinzu, wir erinnern dich pünktlich.';

  @override
  String get noDoneReminders => 'Noch nichts erledigt';

  @override
  String get addReminder => 'Erinnerung hinzufügen';

  @override
  String get markedDone => 'Als erledigt markiert';

  @override
  String get markNotDone => 'Als offen markieren';

  @override
  String get reminderDeleted => 'Erinnerung gelöscht';

  @override
  String get newReminder => 'Neue Erinnerung';

  @override
  String get editReminder => 'Erinnerung bearbeiten';

  @override
  String get reminderWhat => 'Woran sollen wir dich erinnern?';

  @override
  String get details => 'Details';

  @override
  String get optional => 'Optional';

  @override
  String get when => 'Wann';

  @override
  String get pickDate => 'Datum wählen';

  @override
  String get date => 'Datum';

  @override
  String get time => 'Uhrzeit';

  @override
  String get saveReminder => 'Erinnerung speichern';

  @override
  String get deleteReminder => 'Erinnerung löschen';

  @override
  String get timePassed => 'Diese Zeit ist vorbei. Wähle eine spätere.';

  @override
  String plannerSubtitle(String weekday, int done, int total) {
    return '$weekday · $done von $total erledigt';
  }

  @override
  String timeRange(String start, String end) {
    return '$start bis $end';
  }

  @override
  String stepsProgress(int done, int total) {
    return '$done von $total Schritten';
  }

  @override
  String unscheduledCount(int count) {
    return 'Ohne Zeit · $count';
  }

  @override
  String get tagHigh => 'Hoch';

  @override
  String get tagGoal => 'Ziel';

  @override
  String get newTask => 'Neue Aufgabe';

  @override
  String get editTask => 'Aufgabe bearbeiten';

  @override
  String get addTask => 'Aufgabe hinzufügen';

  @override
  String get taskField => 'Aufgabe';

  @override
  String get day => 'Tag';

  @override
  String get starts => 'Beginn';

  @override
  String get noTime => 'Keine Zeit';

  @override
  String get setTime => 'Zeit festlegen';

  @override
  String durationMin(int minutes) {
    return '$minutes Min.';
  }

  @override
  String durationH(int hours) {
    return '$hours Std.';
  }

  @override
  String durationHMin(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String get custom => 'Eigene';

  @override
  String get duration => 'Dauer';

  @override
  String get priority => 'Priorität';

  @override
  String get priorityLow => 'Niedrig';

  @override
  String get priorityMedium => 'Mittel';

  @override
  String get priorityHigh => 'Hoch';

  @override
  String get steps => 'Schritte';

  @override
  String get addStep => 'Schritt hinzufügen';

  @override
  String get partOfGoal => 'Teil eines Ziels';

  @override
  String get none => 'Keine';

  @override
  String get remindMe => 'Erinnern';

  @override
  String get remindAtStart => 'Zu Beginn';

  @override
  String remindBefore(String duration) {
    return '$duration vorher';
  }

  @override
  String get addToPlanner => 'Zum Planer hinzufügen';

  @override
  String get saveChanges => 'Änderungen speichern';

  @override
  String get deleteTask => 'Aufgabe löschen';

  @override
  String get taskDeleted => 'Aufgabe gelöscht';

  @override
  String taskStartsAt(String time) {
    return 'Beginnt um $time';
  }

  @override
  String get nothingPlanned => 'Für diesen Tag ist nichts geplant';

  @override
  String activeCount(int count) {
    return '$count aktiv';
  }

  @override
  String get addGoal => 'Ziel hinzufügen';

  @override
  String get thisWeek => 'Diese Woche';

  @override
  String doneOfPlanned(int done, int planned) {
    return '$done von $planned';
  }

  @override
  String get checkInsDone => 'Check-ins erledigt';

  @override
  String get noGoals => 'Noch keine Ziele';

  @override
  String get noGoalsBody => 'Such dir eine kleine Sache für jeden Tag aus.';

  @override
  String streakDays(int count) {
    return '$count Tage in Folge';
  }

  @override
  String moreThisWeek(int count) {
    return 'Noch $count diese Woche';
  }

  @override
  String get weekTargetMet => 'Für diese Woche erledigt';

  @override
  String everyDayLinked(String alarm) {
    return 'Jeden Tag · mit deinem Wecker „$alarm“ verknüpft';
  }

  @override
  String get everyDayLinkedAny => 'Jeden Tag · mit einem Wecker verknüpft';

  @override
  String todayCountOf(int value, int target, String unit) {
    return 'Heute · $value von $target $unit';
  }

  @override
  String get daysDaily => 'Täglich';

  @override
  String get daysWeekdays => 'Werktags';

  @override
  String daysPerWeek(int count) {
    return '$count Tage pro Woche';
  }

  @override
  String reminderAt(String time) {
    return 'Erinnerung um $time';
  }

  @override
  String weeklyDone(int target, int done) {
    return '$target Tage pro Woche · $done erledigt';
  }

  @override
  String addOne(String unit) {
    return '1 $unit';
  }

  @override
  String get newGoal => 'Neues Ziel';

  @override
  String get editGoal => 'Ziel bearbeiten';

  @override
  String get whatsYourGoal => 'Was ist dein Ziel?';

  @override
  String get goalType => 'Art';

  @override
  String get dailyHabit => 'Gewohnheit';

  @override
  String get weeklyTarget => 'Wochenziel';

  @override
  String get oneTime => 'Einmalig';

  @override
  String get whichDays => 'Welche Tage';

  @override
  String get timesAWeek => 'Mal pro Woche';

  @override
  String get goalIcon => 'Symbol';

  @override
  String get off => 'Aus';

  @override
  String get trackStreak => 'Serie verfolgen';

  @override
  String get goalReminderInfo =>
      'Eine tägliche Erinnerung wird für dich angelegt.';

  @override
  String get saveGoal => 'Ziel speichern';

  @override
  String get deleteGoal => 'Ziel löschen';

  @override
  String get goalDeleted => 'Ziel gelöscht';

  @override
  String countIt(int target, String unit) {
    return 'Zählen · $target $unit';
  }

  @override
  String onDate(String date) {
    return 'Am $date';
  }

  @override
  String get completed => 'Erledigt';

  @override
  String get decrease => 'Weniger';

  @override
  String get increase => 'Mehr';

  @override
  String onOffCount(int on, int off) {
    return '$on an · $off aus';
  }

  @override
  String get addLocationAlarm => 'Ortswecker hinzufügen';

  @override
  String get watchingLocation => 'Dein Standort wird verfolgt';

  @override
  String get yourPlaces => 'Deine Orte';

  @override
  String distanceAway(String distance) {
    return '$distance entfernt';
  }

  @override
  String rangToday(String time) {
    return 'Heute um $time geklingelt';
  }

  @override
  String get locationTip =>
      'Wähle einen Punkt auf der Karte, etwa deine Bushaltestelle. Er klingelt einmal, wenn du ankommst, und schaltet sich dann aus.';

  @override
  String get locationAlarmDeleted => 'Ortswecker gelöscht';

  @override
  String get useMyLocation => 'Meinen Standort verwenden';

  @override
  String get saveLocationAlarm => 'Ortswecker speichern';

  @override
  String get pinnedPlace => 'Markierter Ort';

  @override
  String get alwaysLocationTitle => 'Klingeln bei geschlossener App';

  @override
  String get notNow => 'Nicht jetzt';

  @override
  String get locationDenied =>
      'Der Standort ist für Its Time aus. Schalte ihn in den Einstellungen ein, um Ortswecker zu nutzen.';

  @override
  String locationAlarmAt(String time) {
    return 'Ortswecker · $time';
  }

  @override
  String get locationAlarmOnNotif => 'Ein Ortswecker ist an';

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
    return 'etwa $n Min.';
  }

  @override
  String ringsWhenAway(String radius) {
    return 'Klingelt, wenn du $radius entfernt bist. Entspann dich.';
  }

  @override
  String ringsAtRadius(String radius) {
    return 'Klingelt bei $radius';
  }

  @override
  String get liveOn => 'An';

  @override
  String get openMap => 'Karte öffnen';

  @override
  String get stopTracking => 'Verfolgung beenden';

  @override
  String get stopwatchRunning => 'Stoppuhr läuft';

  @override
  String get stopwatchPaused => 'Stoppuhr pausiert';

  @override
  String get turnOffToday => 'Für heute ausschalten';

  @override
  String get everyDay => 'Jeden Tag';

  @override
  String get nextAlarmIn => 'Nächster Wecker in';

  @override
  String get noAlarmsOn => 'Kein Wecker an';

  @override
  String get todayOnly => 'Nur heute';

  @override
  String get alarmSwipeTip =>
      'Tipp: Wisch einen Wecker nach links, um ihn zu löschen';

  @override
  String get alarmDeleted => 'Wecker gelöscht';

  @override
  String alarmSetFor(String time, String left) {
    return 'Wecker gestellt auf $time, in $left';
  }

  @override
  String get newAlarm => 'Neuer Wecker';

  @override
  String get editAlarm => 'Wecker bearbeiten';

  @override
  String ringsInText(String left) {
    return 'Klingelt in $left';
  }

  @override
  String get fieldLabel => 'Name';

  @override
  String get sound => 'Ton';

  @override
  String get vibrate => 'Vibrieren';

  @override
  String get previewAlarm => 'Wecker testen';

  @override
  String get defaultSound => 'Standardton';

  @override
  String get alarmSound => 'Weckton';

  @override
  String get doneAction => 'Fertig';

  @override
  String get yourMusicSelected => 'DEINE MUSIK · AUSGEWÄHLT';

  @override
  String get builtInToneSelected => 'MITGELIEFERTER TON · AUSGEWÄHLT';

  @override
  String fromYourPhone(String length) {
    return 'Von deinem Handy · $length';
  }

  @override
  String get fromYourPhonePlain => 'Von deinem Handy';

  @override
  String get startFromBestPart => 'Ab der besten Stelle starten';

  @override
  String get volume => 'Lautstärke';

  @override
  String get yourMusic => 'Deine Musik';

  @override
  String get chooseFromMusic => 'Aus deiner Musik wählen';

  @override
  String get musicFormats => 'MP3, M4A, WAV oder jeder Song auf deinem Handy';

  @override
  String songStartsAt(String length, String start) {
    return '$length · Startet bei $start';
  }

  @override
  String songRecentlyUsed(String length) {
    return '$length · Zuletzt verwendet';
  }

  @override
  String get recentlyUsed => 'Zuletzt verwendet';

  @override
  String get builtInTones => 'Mitgelieferte Töne';

  @override
  String get toneMorningBreeze => 'Morgenbrise';

  @override
  String get toneSoftBells => 'Sanfte Glocken';

  @override
  String get toneClassicBeep => 'Klassischer Piepton';

  @override
  String get toneCalm => 'Ruhig';

  @override
  String get toneGentle => 'Sanft';

  @override
  String get toneLoud => 'Laut';

  @override
  String get getLouderSlowly => 'Langsam lauter werden';

  @override
  String get play => 'Abspielen';

  @override
  String get songNotAdded => 'Song konnte nicht hinzugefügt werden';

  @override
  String get chooseSong => 'Song wählen';

  @override
  String get searchSongs => 'Songs suchen';

  @override
  String get noSongsOnPhone => 'Keine Songs auf diesem Handy';

  @override
  String get noMatchingSongs => 'Keine passenden Songs';

  @override
  String get musicAccessTitle => 'Zugriff auf deine Musik erlauben';

  @override
  String get musicAccessBody =>
      'Wähle einen Song von deinem Handy zum Aufwachen. Er bleibt auf diesem Handy.';

  @override
  String get browseFiles => 'Stattdessen Dateien durchsuchen';

  @override
  String get unknownArtist => 'Unbekannter Künstler';

  @override
  String startPointAt(String time) {
    return 'Startpunkt, $time';
  }

  @override
  String get tapToChangeProfile => 'Tippen, um Name oder Bild zu ändern';

  @override
  String get settingsProfile => 'Profil';

  @override
  String get settingsNotifications => 'Benachrichtigungen';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get settingsMore => 'Mehr';

  @override
  String get settingName => 'Name';

  @override
  String get profilePicture => 'Profilbild';

  @override
  String get notificationsSub => 'Erinnerungen, Ziele und Tipps';

  @override
  String get reminderAlerts => 'Erinnerungshinweise';

  @override
  String get goalNudges => 'Ziel-Erinnerungen';

  @override
  String get theme => 'Design';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeAuto => 'Auto';

  @override
  String get helpAndFeedback => 'Hilfe und Feedback';

  @override
  String get rateApp => 'It\'s Time bewerten';

  @override
  String get privacyPolicy => 'Datenschutzerklärung';

  @override
  String appVersion(String version) {
    return 'It\'s Time · Version $version';
  }

  @override
  String get notifPausedNote =>
      'Erinnerungen und Ziel-Erinnerungen sind pausiert. Wecker klingeln weiter, weil du sie selbst stellst.';

  @override
  String get notifOffInPhone =>
      'Benachrichtigungen sind in den Telefoneinstellungen aus';

  @override
  String get yourPicture => 'Dein Bild';

  @override
  String get changePicture => 'Bild ändern';

  @override
  String get discardChangesTitle => 'Änderungen verwerfen?';

  @override
  String get discard => 'Verwerfen';

  @override
  String get keepEditing => 'Weiter bearbeiten';

  @override
  String nextAlarmWithLabel(String label) {
    return 'Nächster Wecker · $label';
  }

  @override
  String get noAlarmSet => 'Kein Wecker gestellt';

  @override
  String ringsWithin(String radius) {
    return 'Klingelt bei $radius';
  }

  @override
  String get addAPlace => 'Ort hinzufügen';

  @override
  String get streak => 'Serie';

  @override
  String streakDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String remindersLeft(int count) {
    return 'noch $count';
  }

  @override
  String get noRemindersShort => 'Keine Erinnerungen';

  @override
  String get tapToAddOne => 'Tippen zum Hinzufügen';

  @override
  String get weatherUnavailable => 'Wetter nicht verfügbar';

  @override
  String get weatherClear => 'Klar';

  @override
  String get weatherPartlyCloudy => 'Teilweise bewölkt';

  @override
  String get weatherCloudy => 'Bewölkt';

  @override
  String get weatherFog => 'Nebel';

  @override
  String get weatherDrizzle => 'Nieselregen';

  @override
  String get weatherRain => 'Regen';

  @override
  String get weatherSnow => 'Schnee';

  @override
  String get weatherStorm => 'Gewitter';

  @override
  String get weatherWindy => 'Windig';

  @override
  String weatherLine(String condition, int speed) {
    return '$condition · $speed km/h';
  }

  @override
  String get live => 'Live';

  @override
  String get onTheWayTo => 'Unterwegs nach';

  @override
  String ringsAtRelax(String radius) {
    return 'Klingelt bei $radius. Entspann dich.';
  }

  @override
  String get placeWork => 'Arbeit';

  @override
  String get placeBusStop => 'Haltestelle';

  @override
  String get placeStation => 'Bahnhof';

  @override
  String get placeOther => 'Andere';

  @override
  String get trackingNow => 'Wird verfolgt';

  @override
  String get everyWeekday => 'Jeden Werktag';

  @override
  String reminderNote(String note) {
    return 'Erinnerung: $note';
  }

  @override
  String rangOnDay(String day, String time) {
    return 'Geklingelt $day, $time';
  }

  @override
  String onArrivalWithin(String radius) {
    return 'Bei Ankunft · im Umkreis von $radius';
  }

  @override
  String whenLeaveWithin(String radius) {
    return 'Beim Verlassen · im Umkreis von $radius';
  }

  @override
  String get onArrivalWeekdays => 'Bei Ankunft · Mo bis Fr';

  @override
  String get whenLeaveWeekdays => 'Beim Verlassen · Mo bis Fr';

  @override
  String get stepFindPlace => 'Ort finden';

  @override
  String get stepConfirmAddress => 'Adresse bestätigen';

  @override
  String get stepAlarmDetails => 'Weckerdetails';

  @override
  String get whereShouldItRing => 'Wo soll er klingeln?';

  @override
  String get searchPlaceOrAddress => 'Ort oder Adresse suchen';

  @override
  String get currentLocation => 'Aktueller Standort';

  @override
  String get useWhereIAm => 'Wo ich gerade bin';

  @override
  String get pickOnMap => 'Auf Karte wählen';

  @override
  String get dropAPin => 'Selbst eine Nadel setzen';

  @override
  String get recentPlaces => 'Zuletzt';

  @override
  String get dragMapTip => 'Karte ziehen, um die Nadel zu verschieben';

  @override
  String get findingAddress => 'Adresse wird gesucht …';

  @override
  String get change => 'Ändern';

  @override
  String get confirmPlace => 'Ort bestätigen';

  @override
  String get placeName => 'Name';

  @override
  String get ringMe => 'Klingeln';

  @override
  String get whenIArrive => 'Bei Ankunft';

  @override
  String get whenILeave => 'Beim Verlassen';

  @override
  String get withinLabel => 'Umkreis';

  @override
  String get everyTime => 'Jedes Mal';

  @override
  String get addANote => 'Notiz hinzufügen';

  @override
  String get editLocationAlarm => 'Ortswecker bearbeiten';

  @override
  String get deleteLocationAlarmTitle => 'Diesen Ortswecker löschen?';

  @override
  String get deleteLocationAlarmBody =>
      'Dieser Ort wird nicht mehr beobachtet.';

  @override
  String get locationAlarmSaved => 'Ortswecker gespeichert';

  @override
  String get mapType => 'Kartentyp';

  @override
  String get mapStandard => 'Standard';

  @override
  String get mapStandardSub => 'Straßen und Orte';

  @override
  String get mapSatellite => 'Satellit';

  @override
  String get mapSatelliteSub => 'Echte Fotos von oben';

  @override
  String get mapTerrain => 'Gelände';

  @override
  String get mapTerrainSub => 'Hügel und Höhenlinien';

  @override
  String get mapTransit => 'ÖPNV';

  @override
  String get mapTransitSub => 'Bus- und Bahnlinien';

  @override
  String mapTypeChange(String type) {
    return 'Kartentyp: $type. Ändern';
  }

  @override
  String get onTheMap => 'Auf der Karte';

  @override
  String get showMyPlaces => 'Meine Orte zeigen';

  @override
  String get showMyPlacesSub => 'Alle Ortswecker auf der Karte';

  @override
  String get showRingCircles => 'Klingelkreise zeigen';

  @override
  String get showRingCirclesSub => 'Wo jeder klingelt';

  @override
  String get followMe => 'Mir folgen';

  @override
  String get followMeSub => 'Karte auf dich zentriert halten';

  @override
  String get trackingLabel => 'Aktiv';

  @override
  String ringsHere(String radius) {
    return 'Klingelt hier · $radius';
  }

  @override
  String get toGo => 'noch';

  @override
  String get aboutLabel => 'etwa';

  @override
  String get arriveLabel => 'Ankunft';

  @override
  String minutesShort(int n) {
    return '$n Min.';
  }

  @override
  String get batterySaverOn =>
      'Akkusparen an. Wir prüfen öfter, je näher du kommst.';

  @override
  String get ringNow => 'Jetzt klingeln';

  @override
  String get almostThere => 'Du bist fast da!';

  @override
  String get youveLeft => 'Du bist losgegangen!';

  @override
  String getReadyToGetOff(String distance) {
    return 'Noch $distance · mach dich bereit zum Aussteigen';
  }

  @override
  String get dontForgetAnything => 'Vergiss nichts';

  @override
  String remindAtRadius(String radius) {
    return 'Bei $radius erinnern';
  }

  @override
  String get imHereStopAlarm => 'Bin da, Wecker aus';

  @override
  String get noPlacesFoundHint =>
      'Keine Orte gefunden. Versuch es mit einem Ort in der Nähe.';

  @override
  String get cantSearchNow =>
      'Suche gerade nicht möglich. Prüfe deine Verbindung.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get clearSearch => 'Löschen';

  @override
  String get needsLocationAccess => 'Standortzugriff nötig';

  @override
  String get backgroundLocationBody =>
      'Damit er bei Ankunft klingelt, braucht It\'s Time deinen Standort im Hintergrund. Wir speichern oder teilen nie, wohin du gehst.';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ergebnisse',
      one: '1 Ergebnis',
    );
    return '$_temp0';
  }

  @override
  String get couldNotSave =>
      'Speichern fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get settingsBackupSupport => 'Backup & Support';

  @override
  String get cloudBackup => 'Cloud-Backup';

  @override
  String get cloudBackupSub => 'Wecker, Erinnerungen und Notizen sicher online';

  @override
  String get supportId => 'Support-ID';

  @override
  String get supportIdCopied =>
      'Support-ID kopiert. Gib sie an, wenn du uns kontaktierst.';

  @override
  String get cloudBackupOffTitle => 'Cloud-Backup ausschalten?';

  @override
  String get cloudBackupOffBody =>
      'Deine Online-Kopie wird gelöscht. Auf diesem Handy bleibt alles erhalten.';

  @override
  String get turnOff => 'Ausschalten';

  @override
  String get cloudBackupOffFailed =>
      'Backup konnte nicht ausgeschaltet werden. Prüfe deine Verbindung und versuche es erneut.';
}
