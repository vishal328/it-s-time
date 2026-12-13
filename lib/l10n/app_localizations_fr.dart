// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'It\'s Time';

  @override
  String get tagline => 'Des alarmes qui savent où vous êtes';

  @override
  String get chooseLanguageTitle => 'Choisissez votre langue';

  @override
  String get chooseLanguageBody =>
      'Nous avons choisi la langue de votre téléphone. Vous pouvez la changer à tout moment depuis le menu.';

  @override
  String get searchLanguages => 'Rechercher une langue';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get onb1Title => 'Réveillez-vous à l\'heure';

  @override
  String get onb1Body =>
      'Créez des alarmes en quelques secondes, choisissez les jours de répétition et répétez d\'un geste.';

  @override
  String get onb2Title => 'Ne ratez plus votre arrêt';

  @override
  String get onb2Body =>
      'Choisissez un lieu sur la carte. Nous sonnerons à l\'approche, pour que vous puissiez vous détendre en route.';

  @override
  String get onb3Title => 'Retenez l\'essentiel';

  @override
  String get onb3Body =>
      'Rappels, notes, boussole et chronomètre. Tout pour votre journée au même endroit.';

  @override
  String get letsStart => 'C\'est parti';

  @override
  String stepOf(int current, int total) {
    return '$current sur $total';
  }

  @override
  String get skip => 'Passer';

  @override
  String get back => 'Retour';

  @override
  String stepLabel(int n, int total) {
    return 'ÉTAPE $n SUR $total';
  }

  @override
  String get nameTitle => 'Comment doit-on vous appeler ?';

  @override
  String get nameBody =>
      'Nous l\'utilisons pour vous saluer sur l\'Accueil. Vous pouvez le changer à tout moment.';

  @override
  String get yourName => 'Votre prénom';

  @override
  String nameCounter(int count) {
    return '$count/24';
  }

  @override
  String get namePrivacy =>
      'Reste sur votre téléphone. Pas de compte, de numéro ni d\'e-mail.';

  @override
  String get previewOnHome => 'Aperçu sur l\'Accueil';

  @override
  String get avatarTitle => 'Choisissez votre compagnon de réveil';

  @override
  String get avatarBody =>
      'Choisissez un compagnon ou ajoutez votre propre photo. Vous pouvez le changer à tout moment.';

  @override
  String get photo => 'Photo';

  @override
  String get addPhoto => 'Ajouter une photo';

  @override
  String get photoPrivacy => 'Votre photo reste sur ce téléphone.';

  @override
  String get takePhoto => 'Prendre une photo';

  @override
  String get takePhotoSub => 'Utiliser l\'appareil photo';

  @override
  String get chooseGallery => 'Choisir dans la galerie';

  @override
  String get chooseGallerySub => 'Choisissez une photo existante';

  @override
  String get removePicture => 'Supprimer l\'image';

  @override
  String get removePictureSub => 'Revenir à votre initiale';

  @override
  String get cancel => 'Annuler';

  @override
  String get buddyOwl => 'Hibou';

  @override
  String get buddyRooster => 'Coq';

  @override
  String get buddyCat => 'Chat';

  @override
  String get buddyDog => 'Chien';

  @override
  String get buddyFox => 'Renard';

  @override
  String get buddyPanda => 'Panda';

  @override
  String get buddyBunny => 'Lapin';

  @override
  String get buddyPenguin => 'Manchot';

  @override
  String get buddyLion => 'Lion';

  @override
  String get buddyFrog => 'Grenouille';

  @override
  String get buddyKoala => 'Koala';

  @override
  String get permTitle => 'Deux autorisations rapides';

  @override
  String get permBody =>
      'Pour que vos alarmes sonnent et allument l\'écran. Vous pouvez les modifier à tout moment dans Réglages.';

  @override
  String get permNotifTitle => 'Notifications';

  @override
  String get permNotifBody =>
      'Nécessaires pour que les alarmes et rappels sonnent et s\'affichent sur l\'écran verrouillé.';

  @override
  String get allow => 'Autoriser';

  @override
  String get permLocTitle => 'Position';

  @override
  String get permLocBody =>
      'Utilisée uniquement pour les alarmes de lieu, et seulement quand l\'une d\'elles est activée.';

  @override
  String get allowWhileInUse => 'Autoriser pendant l\'utilisation';

  @override
  String get doLater => 'Je le ferai plus tard';

  @override
  String get allowed => 'Autorisé';

  @override
  String get photoPermissionDenied =>
      'L\'autorisation est désactivée. Activez-la dans Réglages pour ajouter une photo.';

  @override
  String get openSettings => 'Ouvrir les réglages';

  @override
  String get goodMorning => 'Bonjour';

  @override
  String get goodAfternoon => 'Bon après-midi';

  @override
  String get goodEvening => 'Bonsoir';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String stepsDone(int done, int total) {
    return '$done sur $total';
  }

  @override
  String get gsLocationSub => 'Sonne quand vous arrivez à votre arrêt';

  @override
  String get tools => 'Outils';

  @override
  String get compass => 'Boussole';

  @override
  String get stopwatch => 'Chronomètre';

  @override
  String get menu => 'Menu';

  @override
  String get home => 'Accueil';

  @override
  String get alarms => 'Alarmes';

  @override
  String get reminders => 'Rappels';

  @override
  String get notes => 'Notes';

  @override
  String get addAlarm => 'Ajouter une alarme';

  @override
  String get comingSoon => 'Bientôt disponible';

  @override
  String get drawerSettings => 'Réglages';

  @override
  String get language => 'Langue';

  @override
  String get appLanguage => 'Langue de l\'app';

  @override
  String phoneLanguage(String language) {
    return 'Langue du téléphone : $language';
  }

  @override
  String get noLanguagesFound => 'Aucune langue trouvée';

  @override
  String get save => 'Enregistrer';

  @override
  String get langNameEn => 'anglais';

  @override
  String get langNameEs => 'espagnol';

  @override
  String get langNamePt => 'portugais';

  @override
  String get langNameFr => 'français';

  @override
  String get langNameHi => 'hindi';

  @override
  String get langNameGu => 'gujarati';

  @override
  String get langNameJa => 'japonais';

  @override
  String get langNameDe => 'allemand';

  @override
  String get langNameRu => 'russe';

  @override
  String get nextAlarm => 'Prochaine alarme';

  @override
  String get snooze => 'Répéter';

  @override
  String get stop => 'Arrêter';

  @override
  String ringsIn(int h, int m) {
    return 'Sonne dans $h h $m min';
  }

  @override
  String snoozeFor(int minutes) {
    return 'Répéter $minutes min';
  }

  @override
  String get defaultAlarmLabel => 'Réveil';

  @override
  String get timeAm => 'AM';

  @override
  String get timePm => 'PM';

  @override
  String get clock24Suffix => '';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get tomorrow => 'Demain';

  @override
  String get yesterday => 'Hier';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '$count note',
    );
    return '$_temp0';
  }

  @override
  String get killWarningTitle => 'It\'s Time a été fermé';

  @override
  String get killWarningBody =>
      'Rouvrez l\'app pour que vos alarmes sonnent à l\'heure.';

  @override
  String get alarmNotifBody => 'Touchez pour arrêter ou répéter';

  @override
  String get reminderNotifTitle => 'Rappel';

  @override
  String get markDone => 'Marquer comme fait';

  @override
  String get planYourDay => 'Planifiez votre journée';

  @override
  String get locationAlarms => 'Alarmes de lieu';

  @override
  String get goals => 'Objectifs';

  @override
  String get editProfile => 'Modifier le profil';

  @override
  String editProfileFor(String name) {
    return 'Modifier le profil, $name';
  }

  @override
  String get closeMenu => 'Fermer le menu';

  @override
  String get newNote => 'Nouvelle note';

  @override
  String get searchNotes => 'Rechercher des notes';

  @override
  String get filterAll => 'Toutes';

  @override
  String get pinned => 'Épinglées';

  @override
  String get noNotesYet => 'Aucune note pour le moment';

  @override
  String get noNotesBody => 'Notez vos listes, idées et projets.';

  @override
  String noNotesMatch(String query) {
    return 'Aucune note ne correspond à « $query »';
  }

  @override
  String get noPinnedNotes =>
      'Aucune note épinglée. Appuyez longuement sur une note pour l\'épingler.';

  @override
  String get note => 'Note';

  @override
  String get pin => 'Épingler';

  @override
  String get unpin => 'Désépingler';

  @override
  String get deleteNote => 'Supprimer la note';

  @override
  String get noteDeleted => 'Note supprimée';

  @override
  String get undo => 'Annuler';

  @override
  String get titleHint => 'Titre';

  @override
  String get startTyping => 'Commencez à écrire';

  @override
  String editedToday(String time) {
    return 'Modifiée aujourd\'hui, $time';
  }

  @override
  String editedYesterday(String time) {
    return 'Modifiée hier, $time';
  }

  @override
  String editedOn(String date, String time) {
    return 'Modifiée le $date, $time';
  }

  @override
  String get savedAutomatically => 'Enregistré automatiquement';

  @override
  String get saving => 'Enregistrement…';

  @override
  String get colorBlue => 'Bleu';

  @override
  String get colorPlain => 'Sans couleur';

  @override
  String get delete => 'Supprimer';

  @override
  String get dirN => 'Nord';

  @override
  String get dirNE => 'Nord-est';

  @override
  String get dirE => 'Est';

  @override
  String get dirSE => 'Sud-est';

  @override
  String get dirS => 'Sud';

  @override
  String get dirSW => 'Sud-ouest';

  @override
  String get dirW => 'Ouest';

  @override
  String get dirNW => 'Nord-ouest';

  @override
  String compassDialLabel(String direction, int degrees) {
    return 'Boussole orientée $direction, $degrees degrés';
  }

  @override
  String get location => 'Position';

  @override
  String get accuracy => 'Précision';

  @override
  String get accuracyHigh => 'Élevée';

  @override
  String get accuracyMedium => 'Moyenne';

  @override
  String get accuracyLow => 'Faible';

  @override
  String get allowLocation => 'Autoriser la position';

  @override
  String get compassTip =>
      'Tenez votre téléphone à plat. Faites un huit pour le calibrer.';

  @override
  String get noCompassTitle => 'Pas de boussole sur ce téléphone';

  @override
  String get noCompassBody =>
      'Ce téléphone n\'a pas le capteur nécessaire à la boussole.';

  @override
  String get readyWhenYouAre => 'Prêt quand vous l\'êtes';

  @override
  String lapCurrent(int n, String time) {
    return 'Tour $n · $time';
  }

  @override
  String lapN(int n) {
    return 'Tour $n';
  }

  @override
  String get lap => 'Tour';

  @override
  String get start => 'Démarrer';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Reprendre';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get fastest => 'Plus rapide';

  @override
  String get slowest => 'Plus lent';

  @override
  String get stopwatchTip =>
      'Touchez Tour pendant qu\'il tourne pour noter chaque tour. Il continue de compter même si vous quittez ou fermez l\'app.';

  @override
  String get stopwatchAtZero => 'Chronomètre à zéro';

  @override
  String stopwatchRunningLabel(String time) {
    return 'Chronomètre en marche, $time';
  }

  @override
  String stopwatchPausedLabel(String time) {
    return 'Chronomètre en pause, $time';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count heures',
      one: '$count heure',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return '$_temp0';
  }

  @override
  String secondsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count secondes',
      one: '$count seconde',
    );
    return '$_temp0';
  }

  @override
  String get quickAdd => 'Ajout rapide';

  @override
  String get whatToAdd => 'Que voulez-vous ajouter ?';

  @override
  String get close => 'Fermer';

  @override
  String get alarm => 'Alarme';

  @override
  String get alarmSub => 'Sonne à une heure précise';

  @override
  String get reminder => 'Rappel';

  @override
  String get reminderSub => 'Un rappel au bon moment';

  @override
  String get locationAlarm => 'Alarme de lieu';

  @override
  String get locationAlarmSub => 'Sonne à votre arrivée';

  @override
  String get noteSub => 'Notez quelque chose';

  @override
  String get planner => 'Planning';

  @override
  String upcomingCount(int count) {
    return '$count à venir';
  }

  @override
  String get tabUpcoming => 'À venir';

  @override
  String get tabDone => 'Terminés';

  @override
  String get overdue => 'En retard';

  @override
  String get later => 'Plus tard';

  @override
  String dayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get repeatDaily => 'Tous les jours';

  @override
  String get repeatWeekly => 'Chaque semaine';

  @override
  String get repeatOnce => 'Une fois';

  @override
  String get repeat => 'Répéter';

  @override
  String get noReminders => 'Aucun rappel pour l’instant';

  @override
  String get noRemindersBody =>
      'Ajoutez-en un et nous vous préviendrons à temps.';

  @override
  String get noDoneReminders => 'Rien de terminé pour l’instant';

  @override
  String get addReminder => 'Ajouter un rappel';

  @override
  String get markedDone => 'Marqué comme terminé';

  @override
  String get markNotDone => 'Marquer comme non terminé';

  @override
  String get reminderDeleted => 'Rappel supprimé';

  @override
  String get newReminder => 'Nouveau rappel';

  @override
  String get editReminder => 'Modifier le rappel';

  @override
  String get reminderWhat => 'De quoi devons-nous vous rappeler ?';

  @override
  String get details => 'Détails';

  @override
  String get optional => 'Facultatif';

  @override
  String get when => 'Quand';

  @override
  String get pickDate => 'Choisir une date';

  @override
  String get date => 'Date';

  @override
  String get time => 'Heure';

  @override
  String get saveReminder => 'Enregistrer le rappel';

  @override
  String get deleteReminder => 'Supprimer le rappel';

  @override
  String get timePassed =>
      'Cette heure est passée. Choisissez-en une plus tard.';

  @override
  String plannerSubtitle(String weekday, int done, int total) {
    return '$weekday · $done sur $total terminés';
  }

  @override
  String timeRange(String start, String end) {
    return '$start à $end';
  }

  @override
  String stepsProgress(int done, int total) {
    return '$done étapes sur $total';
  }

  @override
  String unscheduledCount(int count) {
    return 'Sans horaire · $count';
  }

  @override
  String get tagHigh => 'Haute';

  @override
  String get tagGoal => 'Objectif';

  @override
  String get newTask => 'Nouvelle tâche';

  @override
  String get editTask => 'Modifier la tâche';

  @override
  String get addTask => 'Ajouter une tâche';

  @override
  String get taskField => 'Tâche';

  @override
  String get day => 'Jour';

  @override
  String get starts => 'Début';

  @override
  String get noTime => 'Sans heure';

  @override
  String get setTime => 'Choisir une heure';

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
  String get custom => 'Personnalisé';

  @override
  String get duration => 'Durée';

  @override
  String get priority => 'Priorité';

  @override
  String get priorityLow => 'Basse';

  @override
  String get priorityMedium => 'Moyenne';

  @override
  String get priorityHigh => 'Haute';

  @override
  String get steps => 'Étapes';

  @override
  String get addStep => 'Ajouter une étape';

  @override
  String get partOfGoal => 'Fait partie d’un objectif';

  @override
  String get none => 'Aucun';

  @override
  String get remindMe => 'Me rappeler';

  @override
  String get remindAtStart => 'Au début';

  @override
  String remindBefore(String duration) {
    return '$duration avant';
  }

  @override
  String get addToPlanner => 'Ajouter au planning';

  @override
  String get saveChanges => 'Enregistrer';

  @override
  String get deleteTask => 'Supprimer la tâche';

  @override
  String get taskDeleted => 'Tâche supprimée';

  @override
  String taskStartsAt(String time) {
    return 'Commence à $time';
  }

  @override
  String get nothingPlanned => 'Rien de prévu ce jour-là';

  @override
  String activeCount(int count) {
    return '$count actifs';
  }

  @override
  String get addGoal => 'Ajouter un objectif';

  @override
  String get thisWeek => 'Cette semaine';

  @override
  String doneOfPlanned(int done, int planned) {
    return '$done sur $planned';
  }

  @override
  String get checkInsDone => 'validations faites';

  @override
  String get noGoals => 'Aucun objectif pour l’instant';

  @override
  String get noGoalsBody => 'Choisissez une petite chose à faire chaque jour.';

  @override
  String streakDays(int count) {
    return 'Série de $count jours';
  }

  @override
  String moreThisWeek(int count) {
    return 'Encore $count cette semaine';
  }

  @override
  String get weekTargetMet => 'Atteint cette semaine';

  @override
  String everyDayLinked(String alarm) {
    return 'Chaque jour · lié à votre alarme $alarm';
  }

  @override
  String get everyDayLinkedAny => 'Chaque jour · lié à une alarme';

  @override
  String todayCountOf(int value, int target, String unit) {
    return 'Aujourd’hui · $value sur $target $unit';
  }

  @override
  String get daysDaily => 'Quotidien';

  @override
  String get daysWeekdays => 'En semaine';

  @override
  String daysPerWeek(int count) {
    return '$count jours par semaine';
  }

  @override
  String reminderAt(String time) {
    return 'rappel à $time';
  }

  @override
  String weeklyDone(int target, int done) {
    return '$target jours par semaine · $done faits';
  }

  @override
  String addOne(String unit) {
    return '1 $unit';
  }

  @override
  String get newGoal => 'Nouvel objectif';

  @override
  String get editGoal => 'Modifier l’objectif';

  @override
  String get whatsYourGoal => 'Quel est votre objectif ?';

  @override
  String get goalType => 'Type';

  @override
  String get dailyHabit => 'Habitude';

  @override
  String get weeklyTarget => 'Objectif hebdo';

  @override
  String get oneTime => 'Une fois';

  @override
  String get whichDays => 'Quels jours';

  @override
  String get timesAWeek => 'Fois par semaine';

  @override
  String get goalIcon => 'Icône';

  @override
  String get off => 'Désactivé';

  @override
  String get trackStreak => 'Suivre ma série';

  @override
  String get goalReminderInfo =>
      'Un rappel quotidien est ajouté à vos rappels.';

  @override
  String get saveGoal => 'Enregistrer l’objectif';

  @override
  String get deleteGoal => 'Supprimer l’objectif';

  @override
  String get goalDeleted => 'Objectif supprimé';

  @override
  String countIt(int target, String unit) {
    return 'Compter · $target $unit';
  }

  @override
  String onDate(String date) {
    return 'Le $date';
  }

  @override
  String get completed => 'Terminé';

  @override
  String get decrease => 'Diminuer';

  @override
  String get increase => 'Augmenter';

  @override
  String onOffCount(int on, int off) {
    return '$on activées · $off désactivées';
  }

  @override
  String get addLocationAlarm => 'Ajouter une alarme de lieu';

  @override
  String get watchingLocation => 'Suivi de votre position';

  @override
  String get yourPlaces => 'Vos lieux';

  @override
  String distanceAway(String distance) {
    return 'à $distance';
  }

  @override
  String rangToday(String time) {
    return 'A sonné aujourd’hui, $time';
  }

  @override
  String get locationTip =>
      'Choisissez un point sur la carte, comme votre arrêt de bus. Elle sonne une fois à votre arrivée, puis se désactive.';

  @override
  String get locationAlarmDeleted => 'Alarme de lieu supprimée';

  @override
  String get useMyLocation => 'Utiliser ma position';

  @override
  String get saveLocationAlarm => 'Enregistrer l’alarme de lieu';

  @override
  String get pinnedPlace => 'Lieu épinglé';

  @override
  String get alwaysLocationTitle => 'Sonner app fermée';

  @override
  String get notNow => 'Pas maintenant';

  @override
  String get locationDenied =>
      'La position est désactivée pour Its Time. Activez-la dans les Réglages pour utiliser les alarmes de lieu.';

  @override
  String locationAlarmAt(String time) {
    return 'Alarme de lieu · $time';
  }

  @override
  String get locationAlarmOnNotif => 'Une alarme de lieu est activée';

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
    return 'environ $n min';
  }

  @override
  String ringsWhenAway(String radius) {
    return 'Sonnera quand vous serez à $radius. Détendez-vous.';
  }

  @override
  String ringsAtRadius(String radius) {
    return 'Sonne à $radius';
  }

  @override
  String get liveOn => 'Activée';

  @override
  String get openMap => 'Ouvrir la carte';

  @override
  String get stopTracking => 'Arrêter le suivi';

  @override
  String get stopwatchRunning => 'Chronomètre en marche';

  @override
  String get stopwatchPaused => 'Chronomètre en pause';

  @override
  String get turnOffToday => 'Désactiver pour aujourd’hui';

  @override
  String get everyDay => 'Tous les jours';

  @override
  String get nextAlarmIn => 'Prochaine alarme dans';

  @override
  String get noAlarmsOn => 'Aucune alarme activée';

  @override
  String get todayOnly => 'Aujourd\'hui seulement';

  @override
  String get alarmSwipeTip =>
      'Astuce : balayez une alarme vers la gauche pour la supprimer';

  @override
  String get alarmDeleted => 'Alarme supprimée';

  @override
  String alarmSetFor(String time, String left) {
    return 'Alarme réglée à $time, dans $left';
  }

  @override
  String get newAlarm => 'Nouvelle alarme';

  @override
  String get editAlarm => 'Modifier l\'alarme';

  @override
  String ringsInText(String left) {
    return 'Sonne dans $left';
  }

  @override
  String get fieldLabel => 'Libellé';

  @override
  String get sound => 'Son';

  @override
  String get vibrate => 'Vibreur';

  @override
  String get previewAlarm => 'Tester l\'alarme';

  @override
  String get defaultSound => 'Son par défaut';

  @override
  String get alarmSound => 'Son de l\'alarme';

  @override
  String get doneAction => 'OK';

  @override
  String get yourMusicSelected => 'VOTRE MUSIQUE · CHOISIE';

  @override
  String get builtInToneSelected => 'SONNERIE INTÉGRÉE · CHOISIE';

  @override
  String fromYourPhone(String length) {
    return 'Depuis votre téléphone · $length';
  }

  @override
  String get fromYourPhonePlain => 'Depuis votre téléphone';

  @override
  String get startFromBestPart => 'Commencer au meilleur moment';

  @override
  String get volume => 'Volume';

  @override
  String get yourMusic => 'Votre musique';

  @override
  String get chooseFromMusic => 'Choisir dans votre musique';

  @override
  String get musicFormats =>
      'MP3, M4A, WAV ou n\'importe quel morceau de votre téléphone';

  @override
  String songStartsAt(String length, String start) {
    return '$length · Commence à $start';
  }

  @override
  String songRecentlyUsed(String length) {
    return '$length · Utilisé récemment';
  }

  @override
  String get recentlyUsed => 'Utilisé récemment';

  @override
  String get builtInTones => 'Sonneries intégrées';

  @override
  String get toneMorningBreeze => 'Brise du matin';

  @override
  String get toneSoftBells => 'Cloches douces';

  @override
  String get toneClassicBeep => 'Bip classique';

  @override
  String get toneCalm => 'Calme';

  @override
  String get toneGentle => 'Doux';

  @override
  String get toneLoud => 'Fort';

  @override
  String get getLouderSlowly => 'Monter le son progressivement';

  @override
  String get play => 'Lire';

  @override
  String get songNotAdded => 'Impossible d\'ajouter ce morceau';

  @override
  String get chooseSong => 'Choisir un morceau';

  @override
  String get searchSongs => 'Rechercher des morceaux';

  @override
  String get noSongsOnPhone => 'Aucun morceau sur ce téléphone';

  @override
  String get noMatchingSongs => 'Aucun morceau correspondant';

  @override
  String get musicAccessTitle => 'Autoriser l\'accès à votre musique';

  @override
  String get musicAccessBody =>
      'Choisissez un morceau de votre téléphone pour vous réveiller. Il reste sur ce téléphone.';

  @override
  String get browseFiles => 'Parcourir les fichiers';

  @override
  String get unknownArtist => 'Artiste inconnu';

  @override
  String startPointAt(String time) {
    return 'Point de départ, $time';
  }

  @override
  String get tapToChangeProfile => 'Touchez pour changer le nom ou la photo';

  @override
  String get settingsProfile => 'Profil';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsAppearance => 'Apparence';

  @override
  String get settingsMore => 'Plus';

  @override
  String get settingName => 'Nom';

  @override
  String get profilePicture => 'Photo de profil';

  @override
  String get notificationsSub => 'Rappels, objectifs et conseils';

  @override
  String get reminderAlerts => 'Alertes de rappel';

  @override
  String get goalNudges => 'Rappels d’objectifs';

  @override
  String get theme => 'Thème';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeAuto => 'Auto';

  @override
  String get helpAndFeedback => 'Aide et commentaires';

  @override
  String get rateApp => 'Noter It\'s Time';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String appVersion(String version) {
    return 'It\'s Time · Version $version';
  }

  @override
  String get notifPausedNote =>
      'Les rappels et rappels d’objectifs sont en pause. Les alarmes sonnent toujours, car c’est vous qui les réglez.';

  @override
  String get notifOffInPhone =>
      'Les notifications sont désactivées dans les réglages du téléphone';

  @override
  String get yourPicture => 'Votre photo';

  @override
  String get changePicture => 'Changer la photo';

  @override
  String get discardChangesTitle => 'Abandonner les modifications ?';

  @override
  String get discard => 'Abandonner';

  @override
  String get keepEditing => 'Continuer';

  @override
  String nextAlarmWithLabel(String label) {
    return 'Prochaine alarme · $label';
  }

  @override
  String get noAlarmSet => 'Aucune alarme';

  @override
  String ringsWithin(String radius) {
    return 'Sonne à $radius';
  }

  @override
  String get addAPlace => 'Ajouter un lieu';

  @override
  String get streak => 'Série';

  @override
  String streakDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String remindersLeft(int count) {
    return 'encore $count';
  }

  @override
  String get noRemindersShort => 'Aucun rappel';

  @override
  String get tapToAddOne => 'Touchez pour en ajouter';

  @override
  String get weatherUnavailable => 'Météo indisponible';

  @override
  String get weatherClear => 'Dégagé';

  @override
  String get weatherPartlyCloudy => 'Partiellement nuageux';

  @override
  String get weatherCloudy => 'Nuageux';

  @override
  String get weatherFog => 'Brouillard';

  @override
  String get weatherDrizzle => 'Bruine';

  @override
  String get weatherRain => 'Pluie';

  @override
  String get weatherSnow => 'Neige';

  @override
  String get weatherStorm => 'Orage';

  @override
  String get weatherWindy => 'Venteux';

  @override
  String weatherLine(String condition, int speed) {
    return '$condition · $speed km/h';
  }

  @override
  String get live => 'En direct';

  @override
  String get onTheWayTo => 'En route vers';

  @override
  String ringsAtRelax(String radius) {
    return 'Sonne à $radius. Détendez-vous.';
  }

  @override
  String get placeWork => 'Travail';

  @override
  String get placeBusStop => 'Arrêt de bus';

  @override
  String get placeStation => 'Gare';

  @override
  String get placeOther => 'Autre';

  @override
  String get trackingNow => 'Suivi en cours';

  @override
  String get everyWeekday => 'Chaque jour de semaine';

  @override
  String reminderNote(String note) {
    return 'Rappel : $note';
  }

  @override
  String rangOnDay(String day, String time) {
    return 'A sonné $day, $time';
  }

  @override
  String onArrivalWithin(String radius) {
    return 'À l\'arrivée · à $radius';
  }

  @override
  String whenLeaveWithin(String radius) {
    return 'En partant · à $radius';
  }

  @override
  String get onArrivalWeekdays => 'À l\'arrivée · lun à ven';

  @override
  String get whenLeaveWeekdays => 'En partant · lun à ven';

  @override
  String get stepFindPlace => 'Trouvez le lieu';

  @override
  String get stepConfirmAddress => 'Confirmez l\'adresse';

  @override
  String get stepAlarmDetails => 'Détails de l\'alarme';

  @override
  String get whereShouldItRing => 'Où doit-elle sonner ?';

  @override
  String get searchPlaceOrAddress => 'Cherchez un lieu ou une adresse';

  @override
  String get currentLocation => 'Position actuelle';

  @override
  String get useWhereIAm => 'Utiliser où je suis';

  @override
  String get pickOnMap => 'Choisir sur la carte';

  @override
  String get dropAPin => 'Placez une épingle';

  @override
  String get recentPlaces => 'Récents';

  @override
  String get dragMapTip => 'Faites glisser la carte pour déplacer l\'épingle';

  @override
  String get findingAddress => 'Recherche de l\'adresse…';

  @override
  String get change => 'Modifier';

  @override
  String get confirmPlace => 'Confirmer le lieu';

  @override
  String get placeName => 'Nom';

  @override
  String get ringMe => 'Me prévenir';

  @override
  String get whenIArrive => 'À l\'arrivée';

  @override
  String get whenILeave => 'En partant';

  @override
  String get withinLabel => 'Distance';

  @override
  String get everyTime => 'À chaque fois';

  @override
  String get addANote => 'Ajouter une note';

  @override
  String get editLocationAlarm => 'Modifier l\'alarme de lieu';

  @override
  String get deleteLocationAlarmTitle => 'Supprimer cette alarme de lieu ?';

  @override
  String get deleteLocationAlarmBody => 'Ce lieu ne sera plus surveillé.';

  @override
  String get locationAlarmSaved => 'Alarme de lieu enregistrée';

  @override
  String get mapType => 'Type de carte';

  @override
  String get mapStandard => 'Standard';

  @override
  String get mapStandardSub => 'Rues et lieux';

  @override
  String get mapSatellite => 'Satellite';

  @override
  String get mapSatelliteSub => 'Vraies photos vues d\'en haut';

  @override
  String get mapTerrain => 'Relief';

  @override
  String get mapTerrainSub => 'Collines et courbes de niveau';

  @override
  String get mapTransit => 'Transports';

  @override
  String get mapTransitSub => 'Lignes de bus et de train';

  @override
  String mapTypeChange(String type) {
    return 'Type de carte : $type. Modifier';
  }

  @override
  String get onTheMap => 'Sur la carte';

  @override
  String get showMyPlaces => 'Afficher mes lieux';

  @override
  String get showMyPlacesSub => 'Toutes vos alarmes de lieu sur la carte';

  @override
  String get showRingCircles => 'Afficher les cercles';

  @override
  String get showRingCirclesSub => 'La distance où chacune sonne';

  @override
  String get followMe => 'Me suivre';

  @override
  String get followMeSub => 'Garder la carte centrée sur vous';

  @override
  String get trackingLabel => 'Suivi';

  @override
  String ringsHere(String radius) {
    return 'Sonne ici · $radius';
  }

  @override
  String get toGo => 'restants';

  @override
  String get aboutLabel => 'environ';

  @override
  String get arriveLabel => 'arrivée';

  @override
  String minutesShort(int n) {
    return '$n min';
  }

  @override
  String get batterySaverOn =>
      'Économie de batterie activée. Nous vérifions plus souvent à l\'approche.';

  @override
  String get ringNow => 'Sonner';

  @override
  String get almostThere => 'Vous y êtes presque !';

  @override
  String get youveLeft => 'Vous êtes parti !';

  @override
  String getReadyToGetOff(String distance) {
    return 'À $distance · préparez-vous à descendre';
  }

  @override
  String get dontForgetAnything => 'N\'oubliez rien';

  @override
  String remindAtRadius(String radius) {
    return 'Rappeler à $radius';
  }

  @override
  String get imHereStopAlarm => 'J\'y suis, arrêter';

  @override
  String get noPlacesFoundHint =>
      'Aucun lieu trouvé. Essayez un repère proche.';

  @override
  String get cantSearchNow =>
      'Recherche impossible pour le moment. Vérifiez votre connexion.';

  @override
  String get retry => 'Réessayer';

  @override
  String get clearSearch => 'Effacer';

  @override
  String get needsLocationAccess => 'Accès à la position requis';

  @override
  String get backgroundLocationBody =>
      'Pour sonner à votre arrivée, It\'s Time a besoin de votre position en arrière-plan. Nous ne stockons ni ne partageons jamais vos trajets.';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count résultats',
      one: '1 résultat',
    );
    return '$_temp0';
  }

  @override
  String get couldNotSave => 'Impossible d\'enregistrer. Veuillez réessayer.';

  @override
  String get settingsBackupSupport => 'Sauvegarde et assistance';

  @override
  String get cloudBackup => 'Sauvegarde cloud';

  @override
  String get cloudBackupSub => 'Alarmes, rappels et notes en sécurité en ligne';

  @override
  String get supportId => 'ID d\'assistance';

  @override
  String get supportIdCopied =>
      'ID d\'assistance copié. Partage-le quand tu nous contactes.';

  @override
  String get cloudBackupOffTitle => 'Désactiver la sauvegarde cloud ?';

  @override
  String get cloudBackupOffBody =>
      'Ta copie en ligne sera supprimée. Tout reste sur ce téléphone.';

  @override
  String get turnOff => 'Désactiver';

  @override
  String get cloudBackupOffFailed =>
      'Impossible de désactiver la sauvegarde. Vérifie ta connexion et réessaie.';
}
