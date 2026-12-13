// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'It\'s Time';

  @override
  String get tagline => 'Будильники, которые знают, где вы';

  @override
  String get chooseLanguageTitle => 'Выберите язык';

  @override
  String get chooseLanguageBody =>
      'Мы выбрали язык вашего телефона. Его можно изменить в любой момент в меню.';

  @override
  String get searchLanguages => 'Поиск языков';

  @override
  String get continueLabel => 'Продолжить';

  @override
  String get onb1Title => 'Просыпайтесь вовремя';

  @override
  String get onb1Body =>
      'Ставьте будильники за секунды, выбирайте дни повтора и откладывайте одним касанием.';

  @override
  String get onb2Title => 'Не проезжайте свою остановку';

  @override
  String get onb2Body =>
      'Выберите место на карте. Мы позвоним, когда вы будете рядом, — отдыхайте в дороге.';

  @override
  String get onb3Title => 'Помните о главном';

  @override
  String get onb3Body =>
      'Напоминания, заметки, компас и секундомер. Всё для вашего дня в одном месте.';

  @override
  String get letsStart => 'Начнём';

  @override
  String stepOf(int current, int total) {
    return '$current из $total';
  }

  @override
  String get skip => 'Пропустить';

  @override
  String get back => 'Назад';

  @override
  String stepLabel(int n, int total) {
    return 'ШАГ $n ИЗ $total';
  }

  @override
  String get nameTitle => 'Как к вам обращаться?';

  @override
  String get nameBody =>
      'Мы приветствуем вас по имени на главном экране. Его можно изменить в любой момент.';

  @override
  String get yourName => 'Ваше имя';

  @override
  String nameCounter(int count) {
    return '$count/24';
  }

  @override
  String get namePrivacy =>
      'Хранится на телефоне. Без аккаунта, номера телефона и почты.';

  @override
  String get previewOnHome => 'Так будет на главном';

  @override
  String get avatarTitle => 'Выберите приятеля для пробуждения';

  @override
  String get avatarBody =>
      'Выберите приятеля или добавьте своё фото. Это можно изменить в любой момент.';

  @override
  String get photo => 'Фото';

  @override
  String get addPhoto => 'Добавить фото';

  @override
  String get photoPrivacy => 'Ваше фото остаётся на этом телефоне.';

  @override
  String get takePhoto => 'Сделать фото';

  @override
  String get takePhotoSub => 'Использовать камеру';

  @override
  String get chooseGallery => 'Выбрать из галереи';

  @override
  String get chooseGallerySub => 'Выберите готовое фото';

  @override
  String get removePicture => 'Удалить изображение';

  @override
  String get removePictureSub => 'Вернуть инициал';

  @override
  String get cancel => 'Отмена';

  @override
  String get buddyOwl => 'Сова';

  @override
  String get buddyRooster => 'Петух';

  @override
  String get buddyCat => 'Кот';

  @override
  String get buddyDog => 'Пёс';

  @override
  String get buddyFox => 'Лиса';

  @override
  String get buddyPanda => 'Панда';

  @override
  String get buddyBunny => 'Кролик';

  @override
  String get buddyPenguin => 'Пингвин';

  @override
  String get buddyLion => 'Лев';

  @override
  String get buddyFrog => 'Лягушка';

  @override
  String get buddyKoala => 'Коала';

  @override
  String get permTitle => 'Два быстрых разрешения';

  @override
  String get permBody =>
      'Чтобы будильники звонили и включали экран. Это можно изменить в любой момент в Настройках.';

  @override
  String get permNotifTitle => 'Уведомления';

  @override
  String get permNotifBody =>
      'Нужны, чтобы будильники и напоминания звонили и отображались на экране блокировки.';

  @override
  String get allow => 'Разрешить';

  @override
  String get permLocTitle => 'Геолокация';

  @override
  String get permLocBody =>
      'Используется только для будильников по месту и только когда такой включён.';

  @override
  String get allowWhileInUse => 'Разрешить при использовании';

  @override
  String get doLater => 'Сделаю позже';

  @override
  String get allowed => 'Разрешено';

  @override
  String get photoPermissionDenied =>
      'Разрешение выключено. Включите его в Настройках, чтобы добавить фото.';

  @override
  String get openSettings => 'Открыть настройки';

  @override
  String get goodMorning => 'Доброе утро';

  @override
  String get goodAfternoon => 'Добрый день';

  @override
  String get goodEvening => 'Добрый вечер';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String stepsDone(int done, int total) {
    return '$done из $total';
  }

  @override
  String get gsLocationSub => 'Звонит, когда вы доберётесь до остановки';

  @override
  String get tools => 'Инструменты';

  @override
  String get compass => 'Компас';

  @override
  String get stopwatch => 'Секундомер';

  @override
  String get menu => 'Меню';

  @override
  String get home => 'Главная';

  @override
  String get alarms => 'Будильники';

  @override
  String get reminders => 'Напоминания';

  @override
  String get notes => 'Заметки';

  @override
  String get addAlarm => 'Добавить будильник';

  @override
  String get comingSoon => 'Скоро';

  @override
  String get drawerSettings => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get appLanguage => 'Язык приложения';

  @override
  String phoneLanguage(String language) {
    return 'Язык телефона: $language';
  }

  @override
  String get noLanguagesFound => 'Языки не найдены';

  @override
  String get save => 'Сохранить';

  @override
  String get langNameEn => 'английский';

  @override
  String get langNameEs => 'испанский';

  @override
  String get langNamePt => 'португальский';

  @override
  String get langNameFr => 'французский';

  @override
  String get langNameHi => 'хинди';

  @override
  String get langNameGu => 'гуджарати';

  @override
  String get langNameJa => 'японский';

  @override
  String get langNameDe => 'немецкий';

  @override
  String get langNameRu => 'русский';

  @override
  String get nextAlarm => 'Следующий будильник';

  @override
  String get snooze => 'Отложить';

  @override
  String get stop => 'Стоп';

  @override
  String ringsIn(int h, int m) {
    return 'Зазвонит через $h ч $m мин';
  }

  @override
  String snoozeFor(int minutes) {
    return 'Отложить на $minutes мин';
  }

  @override
  String get defaultAlarmLabel => 'Подъём';

  @override
  String get timeAm => 'AM';

  @override
  String get timePm => 'PM';

  @override
  String get clock24Suffix => '';

  @override
  String get today => 'Сегодня';

  @override
  String get tomorrow => 'Завтра';

  @override
  String get yesterday => 'Вчера';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заметки',
      many: '$count заметок',
      few: '$count заметки',
      one: '$count заметка',
    );
    return '$_temp0';
  }

  @override
  String get killWarningTitle => 'It\'s Time закрыто';

  @override
  String get killWarningBody =>
      'Откройте приложение снова, чтобы будильники звонили вовремя.';

  @override
  String get alarmNotifBody => 'Нажмите, чтобы остановить или отложить';

  @override
  String get reminderNotifTitle => 'Напоминание';

  @override
  String get markDone => 'Готово';

  @override
  String get planYourDay => 'Планы на день';

  @override
  String get locationAlarms => 'Будильники по месту';

  @override
  String get goals => 'Цели';

  @override
  String get editProfile => 'Изменить профиль';

  @override
  String editProfileFor(String name) {
    return 'Изменить профиль, $name';
  }

  @override
  String get closeMenu => 'Закрыть меню';

  @override
  String get newNote => 'Новая заметка';

  @override
  String get searchNotes => 'Поиск заметок';

  @override
  String get filterAll => 'Все';

  @override
  String get pinned => 'Закреплённые';

  @override
  String get noNotesYet => 'Заметок пока нет';

  @override
  String get noNotesBody => 'Записывайте списки, идеи и планы.';

  @override
  String noNotesMatch(String query) {
    return 'Нет заметок по запросу «$query»';
  }

  @override
  String get noPinnedNotes =>
      'Нет закреплённых заметок. Нажмите и удерживайте заметку, чтобы закрепить её.';

  @override
  String get note => 'Заметка';

  @override
  String get pin => 'Закрепить';

  @override
  String get unpin => 'Открепить';

  @override
  String get deleteNote => 'Удалить заметку';

  @override
  String get noteDeleted => 'Заметка удалена';

  @override
  String get undo => 'Отменить';

  @override
  String get titleHint => 'Заголовок';

  @override
  String get startTyping => 'Начните печатать';

  @override
  String editedToday(String time) {
    return 'Изменено сегодня, $time';
  }

  @override
  String editedYesterday(String time) {
    return 'Изменено вчера, $time';
  }

  @override
  String editedOn(String date, String time) {
    return 'Изменено $date, $time';
  }

  @override
  String get savedAutomatically => 'Сохранено автоматически';

  @override
  String get saving => 'Сохранение…';

  @override
  String get colorBlue => 'Синий';

  @override
  String get colorPlain => 'Без цвета';

  @override
  String get delete => 'Удалить';

  @override
  String get dirN => 'Север';

  @override
  String get dirNE => 'Северо-восток';

  @override
  String get dirE => 'Восток';

  @override
  String get dirSE => 'Юго-восток';

  @override
  String get dirS => 'Юг';

  @override
  String get dirSW => 'Юго-запад';

  @override
  String get dirW => 'Запад';

  @override
  String get dirNW => 'Северо-запад';

  @override
  String compassDialLabel(String direction, int degrees) {
    return 'Компас указывает на $direction, $degrees градусов';
  }

  @override
  String get location => 'Местоположение';

  @override
  String get accuracy => 'Точность';

  @override
  String get accuracyHigh => 'Высокая';

  @override
  String get accuracyMedium => 'Средняя';

  @override
  String get accuracyLow => 'Низкая';

  @override
  String get allowLocation => 'Разрешить геолокацию';

  @override
  String get compassTip =>
      'Держите телефон горизонтально. Для калибровки водите им восьмёркой.';

  @override
  String get noCompassTitle => 'На этом телефоне нет компаса';

  @override
  String get noCompassBody =>
      'В этом телефоне нет датчика, нужного для компаса.';

  @override
  String get readyWhenYouAre => 'Готов, когда вы готовы';

  @override
  String lapCurrent(int n, String time) {
    return 'Круг $n · $time';
  }

  @override
  String lapN(int n) {
    return 'Круг $n';
  }

  @override
  String get lap => 'Круг';

  @override
  String get start => 'Старт';

  @override
  String get pause => 'Пауза';

  @override
  String get resume => 'Продолжить';

  @override
  String get reset => 'Сбросить';

  @override
  String get fastest => 'Быстрый';

  @override
  String get slowest => 'Медленный';

  @override
  String get stopwatchTip =>
      'Нажимайте «Круг» во время отсчёта, чтобы записать каждый круг. Отсчёт продолжается, даже если выйти из приложения или закрыть его.';

  @override
  String get stopwatchAtZero => 'Секундомер на нуле';

  @override
  String stopwatchRunningLabel(String time) {
    return 'Секундомер идёт, $time';
  }

  @override
  String stopwatchPausedLabel(String time) {
    return 'Секундомер на паузе, $time';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count часа',
      many: '$count часов',
      few: '$count часа',
      one: '$count час',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты',
      many: '$count минут',
      few: '$count минуты',
      one: '$count минута',
    );
    return '$_temp0';
  }

  @override
  String secondsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count секунды',
      many: '$count секунд',
      few: '$count секунды',
      one: '$count секунда',
    );
    return '$_temp0';
  }

  @override
  String get quickAdd => 'Быстро добавить';

  @override
  String get whatToAdd => 'Что вы хотите добавить?';

  @override
  String get close => 'Закрыть';

  @override
  String get alarm => 'Будильник';

  @override
  String get alarmSub => 'Звонит в заданное время';

  @override
  String get reminder => 'Напоминание';

  @override
  String get reminderSub => 'Подсказка в нужный момент';

  @override
  String get locationAlarm => 'Будильник по месту';

  @override
  String get locationAlarmSub => 'Звонит, когда вы приедете';

  @override
  String get noteSub => 'Запишите что-нибудь';

  @override
  String get planner => 'Планер';

  @override
  String upcomingCount(int count) {
    return 'Предстоит: $count';
  }

  @override
  String get tabUpcoming => 'Предстоящие';

  @override
  String get tabDone => 'Готово';

  @override
  String get overdue => 'Просрочено';

  @override
  String get later => 'Позже';

  @override
  String dayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get repeatDaily => 'Ежедневно';

  @override
  String get repeatWeekly => 'Еженедельно';

  @override
  String get repeatOnce => 'Один раз';

  @override
  String get repeat => 'Повтор';

  @override
  String get noReminders => 'Напоминаний пока нет';

  @override
  String get noRemindersBody => 'Добавьте напоминание, и мы напомним вовремя.';

  @override
  String get noDoneReminders => 'Пока ничего не выполнено';

  @override
  String get addReminder => 'Добавить напоминание';

  @override
  String get markedDone => 'Отмечено как выполненное';

  @override
  String get markNotDone => 'Отметить как невыполненное';

  @override
  String get reminderDeleted => 'Напоминание удалено';

  @override
  String get newReminder => 'Новое напоминание';

  @override
  String get editReminder => 'Изменить напоминание';

  @override
  String get reminderWhat => 'О чём вам напомнить?';

  @override
  String get details => 'Подробности';

  @override
  String get optional => 'Необязательно';

  @override
  String get when => 'Когда';

  @override
  String get pickDate => 'Выбрать дату';

  @override
  String get date => 'Дата';

  @override
  String get time => 'Время';

  @override
  String get saveReminder => 'Сохранить напоминание';

  @override
  String get deleteReminder => 'Удалить напоминание';

  @override
  String get timePassed => 'Это время уже прошло. Выберите более позднее.';

  @override
  String plannerSubtitle(String weekday, int done, int total) {
    return '$weekday · выполнено $done из $total';
  }

  @override
  String timeRange(String start, String end) {
    return '$start–$end';
  }

  @override
  String stepsProgress(int done, int total) {
    return '$done из $total шагов';
  }

  @override
  String unscheduledCount(int count) {
    return 'Без времени · $count';
  }

  @override
  String get tagHigh => 'Важно';

  @override
  String get tagGoal => 'Цель';

  @override
  String get newTask => 'Новая задача';

  @override
  String get editTask => 'Изменить задачу';

  @override
  String get addTask => 'Добавить задачу';

  @override
  String get taskField => 'Задача';

  @override
  String get day => 'День';

  @override
  String get starts => 'Начало';

  @override
  String get noTime => 'Без времени';

  @override
  String get setTime => 'Указать время';

  @override
  String durationMin(int minutes) {
    return '$minutes мин';
  }

  @override
  String durationH(int hours) {
    return '$hours ч';
  }

  @override
  String durationHMin(int hours, int minutes) {
    return '$hours ч $minutes мин';
  }

  @override
  String get custom => 'Своё';

  @override
  String get duration => 'Длительность';

  @override
  String get priority => 'Приоритет';

  @override
  String get priorityLow => 'Низкий';

  @override
  String get priorityMedium => 'Средний';

  @override
  String get priorityHigh => 'Высокий';

  @override
  String get steps => 'Шаги';

  @override
  String get addStep => 'Добавить шаг';

  @override
  String get partOfGoal => 'Часть цели';

  @override
  String get none => 'Нет';

  @override
  String get remindMe => 'Напомнить';

  @override
  String get remindAtStart => 'В начале';

  @override
  String remindBefore(String duration) {
    return 'За $duration';
  }

  @override
  String get addToPlanner => 'Добавить в планер';

  @override
  String get saveChanges => 'Сохранить изменения';

  @override
  String get deleteTask => 'Удалить задачу';

  @override
  String get taskDeleted => 'Задача удалена';

  @override
  String taskStartsAt(String time) {
    return 'Начало в $time';
  }

  @override
  String get nothingPlanned => 'На этот день ничего не запланировано';

  @override
  String activeCount(int count) {
    return 'Активных: $count';
  }

  @override
  String get addGoal => 'Добавить цель';

  @override
  String get thisWeek => 'На этой неделе';

  @override
  String doneOfPlanned(int done, int planned) {
    return '$done из $planned';
  }

  @override
  String get checkInsDone => 'отметок сделано';

  @override
  String get noGoals => 'Целей пока нет';

  @override
  String get noGoalsBody => 'Выберите одно маленькое дело на каждый день.';

  @override
  String streakDays(int count) {
    return 'Серия: $count дн.';
  }

  @override
  String moreThisWeek(int count) {
    return 'Ещё $count на этой неделе';
  }

  @override
  String get weekTargetMet => 'На этой неделе выполнено';

  @override
  String everyDayLinked(String alarm) {
    return 'Каждый день · связано с будильником «$alarm»';
  }

  @override
  String get everyDayLinkedAny => 'Каждый день · связано с будильником';

  @override
  String todayCountOf(int value, int target, String unit) {
    return 'Сегодня · $value из $target $unit';
  }

  @override
  String get daysDaily => 'Ежедневно';

  @override
  String get daysWeekdays => 'По будням';

  @override
  String daysPerWeek(int count) {
    return '$count дн. в неделю';
  }

  @override
  String reminderAt(String time) {
    return 'напоминание в $time';
  }

  @override
  String weeklyDone(int target, int done) {
    return '$target дн. в неделю · сделано $done';
  }

  @override
  String addOne(String unit) {
    return '1 $unit';
  }

  @override
  String get newGoal => 'Новая цель';

  @override
  String get editGoal => 'Изменить цель';

  @override
  String get whatsYourGoal => 'Какая у вас цель?';

  @override
  String get goalType => 'Тип';

  @override
  String get dailyHabit => 'Привычка';

  @override
  String get weeklyTarget => 'Цель на неделю';

  @override
  String get oneTime => 'Разовая';

  @override
  String get whichDays => 'По каким дням';

  @override
  String get timesAWeek => 'Раз в неделю';

  @override
  String get goalIcon => 'Значок';

  @override
  String get off => 'Выкл.';

  @override
  String get trackStreak => 'Считать серию';

  @override
  String get goalReminderInfo =>
      'В напоминания будет добавлено ежедневное напоминание.';

  @override
  String get saveGoal => 'Сохранить цель';

  @override
  String get deleteGoal => 'Удалить цель';

  @override
  String get goalDeleted => 'Цель удалена';

  @override
  String countIt(int target, String unit) {
    return 'Считать · $target $unit';
  }

  @override
  String onDate(String date) {
    return '$date';
  }

  @override
  String get completed => 'Выполнено';

  @override
  String get decrease => 'Уменьшить';

  @override
  String get increase => 'Увеличить';

  @override
  String onOffCount(int on, int off) {
    return 'Вкл.: $on · выкл.: $off';
  }

  @override
  String get addLocationAlarm => 'Добавить будильник по месту';

  @override
  String get watchingLocation => 'Следим за вашим местоположением';

  @override
  String get yourPlaces => 'Ваши места';

  @override
  String distanceAway(String distance) {
    return '$distance отсюда';
  }

  @override
  String rangToday(String time) {
    return 'Звонил сегодня в $time';
  }

  @override
  String get locationTip =>
      'Выберите точку на карте, например остановку. Будильник прозвонит один раз, когда вы приедете, и выключится сам.';

  @override
  String get locationAlarmDeleted => 'Будильник по месту удалён';

  @override
  String get useMyLocation => 'Моё местоположение';

  @override
  String get saveLocationAlarm => 'Сохранить будильник по месту';

  @override
  String get pinnedPlace => 'Отмеченное место';

  @override
  String get alwaysLocationTitle => 'Звонить при закрытом приложении';

  @override
  String get notNow => 'Не сейчас';

  @override
  String get locationDenied =>
      'Доступ к местоположению для Its Time выключен. Включите его в настройках, чтобы пользоваться будильниками по месту.';

  @override
  String locationAlarmAt(String time) {
    return 'Будильник по месту · $time';
  }

  @override
  String get locationAlarmOnNotif => 'Включён будильник по месту';

  @override
  String metres(String value) {
    return '$value м';
  }

  @override
  String kilometres(String value) {
    return '$value км';
  }

  @override
  String aboutMinutes(int n) {
    return 'около $n мин';
  }

  @override
  String ringsWhenAway(String radius) {
    return 'Зазвонит, когда останется $radius. Можно отдохнуть.';
  }

  @override
  String ringsAtRadius(String radius) {
    return 'Зазвонит за $radius';
  }

  @override
  String get liveOn => 'Вкл.';

  @override
  String get openMap => 'Открыть карту';

  @override
  String get stopTracking => 'Остановить';

  @override
  String get stopwatchRunning => 'Секундомер идёт';

  @override
  String get stopwatchPaused => 'Секундомер на паузе';

  @override
  String get turnOffToday => 'Выключить на сегодня';

  @override
  String get everyDay => 'Каждый день';

  @override
  String get nextAlarmIn => 'Следующий будильник через';

  @override
  String get noAlarmsOn => 'Нет включённых будильников';

  @override
  String get todayOnly => 'Только сегодня';

  @override
  String get alarmSwipeTip =>
      'Совет: смахните будильник влево, чтобы удалить его';

  @override
  String get alarmDeleted => 'Будильник удалён';

  @override
  String alarmSetFor(String time, String left) {
    return 'Будильник на $time, через $left';
  }

  @override
  String get newAlarm => 'Новый будильник';

  @override
  String get editAlarm => 'Изменить будильник';

  @override
  String ringsInText(String left) {
    return 'Зазвонит через $left';
  }

  @override
  String get fieldLabel => 'Название';

  @override
  String get sound => 'Звук';

  @override
  String get vibrate => 'Вибрация';

  @override
  String get previewAlarm => 'Проверить будильник';

  @override
  String get defaultSound => 'Стандартный звук';

  @override
  String get alarmSound => 'Звук будильника';

  @override
  String get doneAction => 'Готово';

  @override
  String get yourMusicSelected => 'ВАША МУЗЫКА · ВЫБРАНО';

  @override
  String get builtInToneSelected => 'ВСТРОЕННЫЙ ЗВУК · ВЫБРАН';

  @override
  String fromYourPhone(String length) {
    return 'С телефона · $length';
  }

  @override
  String get fromYourPhonePlain => 'С телефона';

  @override
  String get startFromBestPart => 'Начать с лучшего места';

  @override
  String get volume => 'Громкость';

  @override
  String get yourMusic => 'Ваша музыка';

  @override
  String get chooseFromMusic => 'Выбрать из своей музыки';

  @override
  String get musicFormats => 'MP3, M4A, WAV или любая песня с телефона';

  @override
  String songStartsAt(String length, String start) {
    return '$length · Начало с $start';
  }

  @override
  String songRecentlyUsed(String length) {
    return '$length · Недавно';
  }

  @override
  String get recentlyUsed => 'Недавно';

  @override
  String get builtInTones => 'Встроенные звуки';

  @override
  String get toneMorningBreeze => 'Утренний бриз';

  @override
  String get toneSoftBells => 'Мягкие колокольчики';

  @override
  String get toneClassicBeep => 'Классический сигнал';

  @override
  String get toneCalm => 'Спокойный';

  @override
  String get toneGentle => 'Мягкий';

  @override
  String get toneLoud => 'Громкий';

  @override
  String get getLouderSlowly => 'Плавно усиливать звук';

  @override
  String get play => 'Воспроизвести';

  @override
  String get songNotAdded => 'Не удалось добавить песню';

  @override
  String get chooseSong => 'Выберите песню';

  @override
  String get searchSongs => 'Поиск песен';

  @override
  String get noSongsOnPhone => 'На телефоне нет песен';

  @override
  String get noMatchingSongs => 'Ничего не найдено';

  @override
  String get musicAccessTitle => 'Разрешите доступ к музыке';

  @override
  String get musicAccessBody =>
      'Выберите любую песню с телефона для будильника. Она остаётся на этом телефоне.';

  @override
  String get browseFiles => 'Выбрать из файлов';

  @override
  String get unknownArtist => 'Неизвестный исполнитель';

  @override
  String startPointAt(String time) {
    return 'Начало, $time';
  }

  @override
  String get tapToChangeProfile => 'Нажмите, чтобы изменить имя или фото';

  @override
  String get settingsProfile => 'Профиль';

  @override
  String get settingsNotifications => 'Уведомления';

  @override
  String get settingsAppearance => 'Оформление';

  @override
  String get settingsMore => 'Ещё';

  @override
  String get settingName => 'Имя';

  @override
  String get profilePicture => 'Фото профиля';

  @override
  String get notificationsSub => 'Напоминания, цели и советы';

  @override
  String get reminderAlerts => 'Оповещения о напоминаниях';

  @override
  String get goalNudges => 'Напоминания о целях';

  @override
  String get theme => 'Тема';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeAuto => 'Авто';

  @override
  String get helpAndFeedback => 'Помощь и отзывы';

  @override
  String get rateApp => 'Оценить It\'s Time';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String appVersion(String version) {
    return 'It\'s Time · Версия $version';
  }

  @override
  String get notifPausedNote =>
      'Напоминания и напоминания о целях приостановлены. Будильники всё равно зазвонят — их ставите вы.';

  @override
  String get notifOffInPhone => 'Уведомления отключены в настройках телефона';

  @override
  String get yourPicture => 'Ваше фото';

  @override
  String get changePicture => 'Изменить фото';

  @override
  String get discardChangesTitle => 'Отменить изменения?';

  @override
  String get discard => 'Отменить';

  @override
  String get keepEditing => 'Продолжить';

  @override
  String nextAlarmWithLabel(String label) {
    return 'Следующий будильник · $label';
  }

  @override
  String get noAlarmSet => 'Будильник не задан';

  @override
  String ringsWithin(String radius) {
    return 'Звонит в $radius';
  }

  @override
  String get addAPlace => 'Добавить место';

  @override
  String get streak => 'Серия';

  @override
  String streakDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String remindersLeft(int count) {
    return 'осталось $count';
  }

  @override
  String get noRemindersShort => 'Нет напоминаний';

  @override
  String get tapToAddOne => 'Нажмите, чтобы добавить';

  @override
  String get weatherUnavailable => 'Погода недоступна';

  @override
  String get weatherClear => 'Ясно';

  @override
  String get weatherPartlyCloudy => 'Переменная облачность';

  @override
  String get weatherCloudy => 'Облачно';

  @override
  String get weatherFog => 'Туман';

  @override
  String get weatherDrizzle => 'Морось';

  @override
  String get weatherRain => 'Дождь';

  @override
  String get weatherSnow => 'Снег';

  @override
  String get weatherStorm => 'Гроза';

  @override
  String get weatherWindy => 'Ветрено';

  @override
  String weatherLine(String condition, int speed) {
    return '$condition · $speed км/ч';
  }

  @override
  String get live => 'В пути';

  @override
  String get onTheWayTo => 'В пути к';

  @override
  String ringsAtRelax(String radius) {
    return 'Зазвонит за $radius. Можно расслабиться.';
  }

  @override
  String get placeWork => 'Работа';

  @override
  String get placeBusStop => 'Остановка';

  @override
  String get placeStation => 'Вокзал';

  @override
  String get placeOther => 'Другое';

  @override
  String get trackingNow => 'Отслеживается';

  @override
  String get everyWeekday => 'По будням';

  @override
  String reminderNote(String note) {
    return 'Напоминание: $note';
  }

  @override
  String rangOnDay(String day, String time) {
    return 'Звонил $day, $time';
  }

  @override
  String onArrivalWithin(String radius) {
    return 'По прибытии · за $radius';
  }

  @override
  String whenLeaveWithin(String radius) {
    return 'При уходе · за $radius';
  }

  @override
  String get onArrivalWeekdays => 'По прибытии · пн–пт';

  @override
  String get whenLeaveWeekdays => 'При уходе · пн–пт';

  @override
  String get stepFindPlace => 'Найдите место';

  @override
  String get stepConfirmAddress => 'Подтвердите адрес';

  @override
  String get stepAlarmDetails => 'Настройки будильника';

  @override
  String get whereShouldItRing => 'Где должен зазвонить?';

  @override
  String get searchPlaceOrAddress => 'Найдите место или адрес';

  @override
  String get currentLocation => 'Где я сейчас';

  @override
  String get useWhereIAm => 'Моё местоположение';

  @override
  String get pickOnMap => 'Выбрать на карте';

  @override
  String get dropAPin => 'Поставьте метку сами';

  @override
  String get recentPlaces => 'Недавние';

  @override
  String get dragMapTip => 'Двигайте карту, чтобы сдвинуть метку';

  @override
  String get findingAddress => 'Ищем адрес…';

  @override
  String get change => 'Изменить';

  @override
  String get confirmPlace => 'Подтвердить место';

  @override
  String get placeName => 'Название';

  @override
  String get ringMe => 'Звонить';

  @override
  String get whenIArrive => 'Когда приеду';

  @override
  String get whenILeave => 'Когда уйду';

  @override
  String get withinLabel => 'Радиус';

  @override
  String get everyTime => 'Каждый раз';

  @override
  String get addANote => 'Добавить заметку';

  @override
  String get editLocationAlarm => 'Изменить будильник';

  @override
  String get deleteLocationAlarmTitle => 'Удалить этот будильник?';

  @override
  String get deleteLocationAlarmBody =>
      'Это место больше не будет отслеживаться.';

  @override
  String get locationAlarmSaved => 'Будильник сохранён';

  @override
  String get mapType => 'Тип карты';

  @override
  String get mapStandard => 'Схема';

  @override
  String get mapStandardSub => 'Улицы и места';

  @override
  String get mapSatellite => 'Спутник';

  @override
  String get mapSatelliteSub => 'Настоящие фото сверху';

  @override
  String get mapTerrain => 'Рельеф';

  @override
  String get mapTerrainSub => 'Холмы и горизонтали';

  @override
  String get mapTransit => 'Транспорт';

  @override
  String get mapTransitSub => 'Автобусы и поезда';

  @override
  String mapTypeChange(String type) {
    return 'Тип карты: $type. Изменить';
  }

  @override
  String get onTheMap => 'На карте';

  @override
  String get showMyPlaces => 'Мои места';

  @override
  String get showMyPlacesSub => 'Все ваши будильники на карте';

  @override
  String get showRingCircles => 'Круги срабатывания';

  @override
  String get showRingCirclesSub => 'Где сработает каждый';

  @override
  String get followMe => 'Следовать за мной';

  @override
  String get followMeSub => 'Держать карту по центру на вас';

  @override
  String get trackingLabel => 'Отслеживание';

  @override
  String ringsHere(String radius) {
    return 'Зазвонит здесь · $radius';
  }

  @override
  String get toGo => 'осталось';

  @override
  String get aboutLabel => 'примерно';

  @override
  String get arriveLabel => 'прибытие';

  @override
  String minutesShort(int n) {
    return '$n мин';
  }

  @override
  String get batterySaverOn =>
      'Экономия заряда. Проверяем чаще, когда вы ближе.';

  @override
  String get ringNow => 'Позвонить';

  @override
  String get almostThere => 'Вы почти на месте!';

  @override
  String get youveLeft => 'Вы ушли!';

  @override
  String getReadyToGetOff(String distance) {
    return 'Осталось $distance · готовьтесь выходить';
  }

  @override
  String get dontForgetAnything => 'Ничего не забудьте';

  @override
  String remindAtRadius(String radius) {
    return 'Напомнить за $radius';
  }

  @override
  String get imHereStopAlarm => 'Я на месте, выключить';

  @override
  String get noPlacesFoundHint =>
      'Ничего не найдено. Попробуйте ближайший ориентир.';

  @override
  String get cantSearchNow =>
      'Сейчас не получается искать. Проверьте подключение.';

  @override
  String get retry => 'Повторить';

  @override
  String get clearSearch => 'Очистить';

  @override
  String get needsLocationAccess => 'Нужен доступ к геоданным';

  @override
  String get backgroundLocationBody =>
      'Чтобы зазвонить по прибытии, It\'s Time нужен доступ к геоданным в фоне. Мы никогда не храним и не передаём, куда вы ходите.';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count результата',
      many: '$count результатов',
      few: '$count результата',
      one: '$count результат',
    );
    return '$_temp0';
  }

  @override
  String get couldNotSave => 'Не удалось сохранить. Попробуйте ещё раз.';

  @override
  String get settingsBackupSupport => 'Резервная копия и поддержка';

  @override
  String get cloudBackup => 'Облачная копия';

  @override
  String get cloudBackupSub =>
      'Будильники, напоминания и заметки в безопасности онлайн';

  @override
  String get supportId => 'ID поддержки';

  @override
  String get supportIdCopied =>
      'ID поддержки скопирован. Сообщите его, когда обратитесь к нам.';

  @override
  String get cloudBackupOffTitle => 'Отключить облачную копию?';

  @override
  String get cloudBackupOffBody =>
      'Ваша онлайн-копия будет удалена. Всё останется на этом телефоне.';

  @override
  String get turnOff => 'Отключить';

  @override
  String get cloudBackupOffFailed =>
      'Не удалось отключить копию. Проверьте подключение и попробуйте снова.';
}
