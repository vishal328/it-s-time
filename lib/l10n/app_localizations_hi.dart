// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'It\'s Time';

  @override
  String get tagline => 'अलार्म जो जानते हैं कि आप कहाँ हैं';

  @override
  String get chooseLanguageTitle => 'अपनी भाषा चुनें';

  @override
  String get chooseLanguageBody =>
      'हमने आपके फ़ोन की भाषा चुनी है। आप इसे कभी भी मेनू से बदल सकते हैं।';

  @override
  String get searchLanguages => 'भाषाएँ खोजें';

  @override
  String get continueLabel => 'आगे बढ़ें';

  @override
  String get onb1Title => 'बिल्कुल समय पर जागें';

  @override
  String get onb1Body =>
      'सेकंडों में अलार्म लगाएँ, दोहराने के दिन चुनें और एक टैप में स्नूज़ करें।';

  @override
  String get onb2Title => 'अपना स्टॉप कभी न चूकें';

  @override
  String get onb2Body =>
      'मैप पर जगह चुनें। पास पहुँचने पर हम घंटी बजाएँगे, ताकि आप रास्ते में आराम कर सकें।';

  @override
  String get onb3Title => 'ज़रूरी बातें याद रखें';

  @override
  String get onb3Body =>
      'रिमाइंडर, नोट्स, कंपास और स्टॉपवॉच। आपके दिन की हर चीज़ एक जगह।';

  @override
  String get letsStart => 'चलिए शुरू करें';

  @override
  String stepOf(int current, int total) {
    return '$total में से $current';
  }

  @override
  String get skip => 'छोड़ें';

  @override
  String get back => 'वापस';

  @override
  String stepLabel(int n, int total) {
    return 'चरण $n / $total';
  }

  @override
  String get nameTitle => 'हम आपको क्या कहकर बुलाएँ?';

  @override
  String get nameBody =>
      'होम पर आपका स्वागत करने के लिए। आप इसे कभी भी बदल सकते हैं।';

  @override
  String get yourName => 'आपका नाम';

  @override
  String nameCounter(int count) {
    return '$count/24';
  }

  @override
  String get namePrivacy =>
      'आपके फ़ोन पर ही रहता है। कोई खाता, फ़ोन नंबर या ईमेल नहीं चाहिए।';

  @override
  String get previewOnHome => 'होम पर पूर्वावलोकन';

  @override
  String get avatarTitle => 'अपना वेक-अप साथी चुनें';

  @override
  String get avatarBody =>
      'कोई साथी चुनें या अपनी फ़ोटो जोड़ें। आप इसे कभी भी बदल सकते हैं।';

  @override
  String get photo => 'फ़ोटो';

  @override
  String get addPhoto => 'फ़ोटो जोड़ें';

  @override
  String get photoPrivacy => 'आपकी फ़ोटो इसी फ़ोन पर रहती है।';

  @override
  String get takePhoto => 'फ़ोटो लें';

  @override
  String get takePhotoSub => 'कैमरा इस्तेमाल करें';

  @override
  String get chooseGallery => 'गैलरी से चुनें';

  @override
  String get chooseGallerySub => 'पहले से मौजूद फ़ोटो चुनें';

  @override
  String get removePicture => 'तस्वीर हटाएँ';

  @override
  String get removePictureSub => 'अपने नाम के पहले अक्षर पर लौटें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get buddyOwl => 'उल्लू';

  @override
  String get buddyRooster => 'मुर्गा';

  @override
  String get buddyCat => 'बिल्ली';

  @override
  String get buddyDog => 'कुत्ता';

  @override
  String get buddyFox => 'लोमड़ी';

  @override
  String get buddyPanda => 'पांडा';

  @override
  String get buddyBunny => 'खरगोश';

  @override
  String get buddyPenguin => 'पेंगुइन';

  @override
  String get buddyLion => 'शेर';

  @override
  String get buddyFrog => 'मेंढक';

  @override
  String get buddyKoala => 'कोआला';

  @override
  String get permTitle => 'दो छोटी अनुमतियाँ';

  @override
  String get permBody =>
      'ताकि आपके अलार्म बज सकें और स्क्रीन जगा सकें। आप इन्हें कभी भी सेटिंग्स में बदल सकते हैं।';

  @override
  String get permNotifTitle => 'सूचनाएँ';

  @override
  String get permNotifBody =>
      'अलार्म और रिमाइंडर बजने और लॉक स्क्रीन पर दिखने के लिए ज़रूरी।';

  @override
  String get allow => 'अनुमति दें';

  @override
  String get permLocTitle => 'लोकेशन';

  @override
  String get permLocBody =>
      'सिर्फ़ लोकेशन अलार्म के लिए, और सिर्फ़ तब जब कोई चालू हो।';

  @override
  String get allowWhileInUse => 'इस्तेमाल के दौरान अनुमति दें';

  @override
  String get doLater => 'मैं बाद में करूँगा';

  @override
  String get allowed => 'अनुमति मिली';

  @override
  String get photoPermissionDenied =>
      'अनुमति बंद है। फ़ोटो जोड़ने के लिए सेटिंग्स में इसे चालू करें।';

  @override
  String get openSettings => 'सेटिंग्स खोलें';

  @override
  String get goodMorning => 'सुप्रभात';

  @override
  String get goodAfternoon => 'नमस्कार';

  @override
  String get goodEvening => 'शुभ संध्या';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String stepsDone(int done, int total) {
    return '$total में से $done';
  }

  @override
  String get gsLocationSub => 'अपने स्टॉप पर पहुँचने पर बजे';

  @override
  String get tools => 'टूल्स';

  @override
  String get compass => 'कंपास';

  @override
  String get stopwatch => 'स्टॉपवॉच';

  @override
  String get menu => 'मेनू';

  @override
  String get home => 'होम';

  @override
  String get alarms => 'अलार्म';

  @override
  String get reminders => 'रिमाइंडर';

  @override
  String get notes => 'नोट्स';

  @override
  String get addAlarm => 'अलार्म जोड़ें';

  @override
  String get comingSoon => 'जल्द आ रहा है';

  @override
  String get drawerSettings => 'सेटिंग्स';

  @override
  String get language => 'भाषा';

  @override
  String get appLanguage => 'ऐप की भाषा';

  @override
  String phoneLanguage(String language) {
    return 'फ़ोन की भाषा: $language';
  }

  @override
  String get noLanguagesFound => 'कोई भाषा नहीं मिली';

  @override
  String get save => 'सेव करें';

  @override
  String get langNameEn => 'अंग्रेज़ी';

  @override
  String get langNameEs => 'स्पेनिश';

  @override
  String get langNamePt => 'पुर्तगाली';

  @override
  String get langNameFr => 'फ़्रेंच';

  @override
  String get langNameHi => 'हिन्दी';

  @override
  String get langNameGu => 'गुजराती';

  @override
  String get langNameJa => 'जापानी';

  @override
  String get langNameDe => 'जर्मन';

  @override
  String get langNameRu => 'रूसी';

  @override
  String get nextAlarm => 'अगला अलार्म';

  @override
  String get snooze => 'स्नूज़';

  @override
  String get stop => 'बंद करें';

  @override
  String ringsIn(int h, int m) {
    return '$h घंटे $m मिनट में बजेगा';
  }

  @override
  String snoozeFor(int minutes) {
    return '$minutes मिनट स्नूज़';
  }

  @override
  String get defaultAlarmLabel => 'उठने का समय';

  @override
  String get timeAm => 'AM';

  @override
  String get timePm => 'PM';

  @override
  String get clock24Suffix => '';

  @override
  String get today => 'आज';

  @override
  String get tomorrow => 'कल';

  @override
  String get yesterday => 'बीता कल';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count नोट',
      one: '1 नोट',
    );
    return '$_temp0';
  }

  @override
  String get killWarningTitle => 'It\'s Time बंद हो गया';

  @override
  String get killWarningBody => 'ऐप फिर से खोलें ताकि आपके अलार्म समय पर बजें।';

  @override
  String get alarmNotifBody => 'बंद या स्नूज़ करने के लिए टैप करें';

  @override
  String get reminderNotifTitle => 'रिमाइंडर';

  @override
  String get markDone => 'पूरा हुआ';

  @override
  String get planYourDay => 'अपना दिन प्लान करें';

  @override
  String get locationAlarms => 'लोकेशन अलार्म';

  @override
  String get goals => 'लक्ष्य';

  @override
  String get editProfile => 'प्रोफ़ाइल बदलें';

  @override
  String editProfileFor(String name) {
    return 'प्रोफ़ाइल बदलें, $name';
  }

  @override
  String get closeMenu => 'मेनू बंद करें';

  @override
  String get newNote => 'नया नोट';

  @override
  String get searchNotes => 'नोट खोजें';

  @override
  String get filterAll => 'सभी';

  @override
  String get pinned => 'पिन किए';

  @override
  String get noNotesYet => 'अभी कोई नोट नहीं';

  @override
  String get noNotesBody => 'सूचियाँ, आइडिया और प्लान लिख लें।';

  @override
  String noNotesMatch(String query) {
    return '\"$query\" से कोई नोट नहीं मिला';
  }

  @override
  String get noPinnedNotes =>
      'कोई पिन किया नोट नहीं। पिन करने के लिए नोट को देर तक दबाएँ।';

  @override
  String get note => 'नोट';

  @override
  String get pin => 'पिन करें';

  @override
  String get unpin => 'पिन हटाएँ';

  @override
  String get deleteNote => 'नोट हटाएँ';

  @override
  String get noteDeleted => 'नोट हटाया गया';

  @override
  String get undo => 'वापस लें';

  @override
  String get titleHint => 'शीर्षक';

  @override
  String get startTyping => 'लिखना शुरू करें';

  @override
  String editedToday(String time) {
    return 'आज बदला गया, $time';
  }

  @override
  String editedYesterday(String time) {
    return 'कल बदला गया, $time';
  }

  @override
  String editedOn(String date, String time) {
    return '$date को बदला गया, $time';
  }

  @override
  String get savedAutomatically => 'अपने आप सेव हुआ';

  @override
  String get saving => 'सेव हो रहा है…';

  @override
  String get colorBlue => 'नीला';

  @override
  String get colorPlain => 'सादा';

  @override
  String get delete => 'हटाएँ';

  @override
  String get dirN => 'उत्तर';

  @override
  String get dirNE => 'उत्तर-पूर्व';

  @override
  String get dirE => 'पूर्व';

  @override
  String get dirSE => 'दक्षिण-पूर्व';

  @override
  String get dirS => 'दक्षिण';

  @override
  String get dirSW => 'दक्षिण-पश्चिम';

  @override
  String get dirW => 'पश्चिम';

  @override
  String get dirNW => 'उत्तर-पश्चिम';

  @override
  String compassDialLabel(String direction, int degrees) {
    return 'कम्पास $direction की ओर, $degrees डिग्री';
  }

  @override
  String get location => 'लोकेशन';

  @override
  String get accuracy => 'सटीकता';

  @override
  String get accuracyHigh => 'अधिक';

  @override
  String get accuracyMedium => 'मध्यम';

  @override
  String get accuracyLow => 'कम';

  @override
  String get allowLocation => 'लोकेशन की अनुमति दें';

  @override
  String get compassTip =>
      'फ़ोन को सीधा पकड़ें। कैलिब्रेट करने के लिए उसे 8 के आकार में घुमाएँ।';

  @override
  String get noCompassTitle => 'इस फ़ोन में कम्पास नहीं है';

  @override
  String get noCompassBody =>
      'इस फ़ोन में वह सेंसर नहीं है जो कम्पास के लिए ज़रूरी है।';

  @override
  String get readyWhenYouAre => 'जब आप तैयार हों';

  @override
  String lapCurrent(int n, String time) {
    return 'लैप $n · $time';
  }

  @override
  String lapN(int n) {
    return 'लैप $n';
  }

  @override
  String get lap => 'लैप';

  @override
  String get start => 'शुरू करें';

  @override
  String get pause => 'रोकें';

  @override
  String get resume => 'फिर शुरू करें';

  @override
  String get reset => 'रीसेट करें';

  @override
  String get fastest => 'सबसे तेज़';

  @override
  String get slowest => 'सबसे धीमा';

  @override
  String get stopwatchTip =>
      'चलते समय हर लैप दर्ज करने के लिए लैप दबाएँ। ऐप छोड़ने या बंद करने पर भी गिनती चलती रहती है।';

  @override
  String get stopwatchAtZero => 'स्टॉपवॉच शून्य पर';

  @override
  String stopwatchRunningLabel(String time) {
    return 'स्टॉपवॉच चल रही है, $time';
  }

  @override
  String stopwatchPausedLabel(String time) {
    return 'स्टॉपवॉच रुकी है, $time';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count घंटे',
      one: '1 घंटा',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count मिनट',
      one: '1 मिनट',
    );
    return '$_temp0';
  }

  @override
  String secondsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सेकंड',
      one: '1 सेकंड',
    );
    return '$_temp0';
  }

  @override
  String get quickAdd => 'जल्दी जोड़ें';

  @override
  String get whatToAdd => 'आप क्या जोड़ना चाहते हैं?';

  @override
  String get close => 'बंद करें';

  @override
  String get alarm => 'अलार्म';

  @override
  String get alarmSub => 'तय समय पर बजे';

  @override
  String get reminder => 'रिमाइंडर';

  @override
  String get reminderSub => 'सही समय पर याद दिलाए';

  @override
  String get locationAlarm => 'लोकेशन अलार्म';

  @override
  String get locationAlarmSub => 'पहुँचने पर बजे';

  @override
  String get noteSub => 'कुछ लिख लें';

  @override
  String get planner => 'प्लानर';

  @override
  String upcomingCount(int count) {
    return '$count आने वाले';
  }

  @override
  String get tabUpcoming => 'आने वाले';

  @override
  String get tabDone => 'पूरे हुए';

  @override
  String get overdue => 'समय निकल गया';

  @override
  String get later => 'बाद में';

  @override
  String dayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get repeatDaily => 'रोज़';

  @override
  String get repeatWeekly => 'हर हफ़्ते';

  @override
  String get repeatOnce => 'एक बार';

  @override
  String get repeat => 'दोहराएँ';

  @override
  String get noReminders => 'अभी कोई रिमाइंडर नहीं';

  @override
  String get noRemindersBody => 'एक जोड़ें, हम आपको समय पर याद दिलाएँगे।';

  @override
  String get noDoneReminders => 'अभी कुछ पूरा नहीं हुआ';

  @override
  String get addReminder => 'रिमाइंडर जोड़ें';

  @override
  String get markedDone => 'पूरा किया गया';

  @override
  String get markNotDone => 'अधूरा करें';

  @override
  String get reminderDeleted => 'रिमाइंडर हटाया गया';

  @override
  String get newReminder => 'नया रिमाइंडर';

  @override
  String get editReminder => 'रिमाइंडर बदलें';

  @override
  String get reminderWhat => 'हम आपको क्या याद दिलाएँ?';

  @override
  String get details => 'विवरण';

  @override
  String get optional => 'वैकल्पिक';

  @override
  String get when => 'कब';

  @override
  String get pickDate => 'तारीख चुनें';

  @override
  String get date => 'तारीख';

  @override
  String get time => 'समय';

  @override
  String get saveReminder => 'रिमाइंडर सेव करें';

  @override
  String get deleteReminder => 'रिमाइंडर हटाएँ';

  @override
  String get timePassed => 'यह समय निकल चुका है। बाद का समय चुनें।';

  @override
  String plannerSubtitle(String weekday, int done, int total) {
    return '$weekday · $total में से $done पूरे';
  }

  @override
  String timeRange(String start, String end) {
    return '$start से $end';
  }

  @override
  String stepsProgress(int done, int total) {
    return '$total में से $done चरण';
  }

  @override
  String unscheduledCount(int count) {
    return 'बिना समय · $count';
  }

  @override
  String get tagHigh => 'ज़रूरी';

  @override
  String get tagGoal => 'लक्ष्य';

  @override
  String get newTask => 'नया काम';

  @override
  String get editTask => 'काम बदलें';

  @override
  String get addTask => 'काम जोड़ें';

  @override
  String get taskField => 'काम';

  @override
  String get day => 'दिन';

  @override
  String get starts => 'शुरू';

  @override
  String get noTime => 'कोई समय नहीं';

  @override
  String get setTime => 'समय चुनें';

  @override
  String durationMin(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String durationH(int hours) {
    return '$hours घंटा';
  }

  @override
  String durationHMin(int hours, int minutes) {
    return '$hours घंटा $minutes मिनट';
  }

  @override
  String get custom => 'अपना';

  @override
  String get duration => 'अवधि';

  @override
  String get priority => 'प्राथमिकता';

  @override
  String get priorityLow => 'कम';

  @override
  String get priorityMedium => 'मध्यम';

  @override
  String get priorityHigh => 'ज़्यादा';

  @override
  String get steps => 'चरण';

  @override
  String get addStep => 'चरण जोड़ें';

  @override
  String get partOfGoal => 'किसी लक्ष्य का हिस्सा';

  @override
  String get none => 'कोई नहीं';

  @override
  String get remindMe => 'याद दिलाएँ';

  @override
  String get remindAtStart => 'शुरू होने पर';

  @override
  String remindBefore(String duration) {
    return '$duration पहले';
  }

  @override
  String get addToPlanner => 'प्लानर में जोड़ें';

  @override
  String get saveChanges => 'बदलाव सेव करें';

  @override
  String get deleteTask => 'काम हटाएँ';

  @override
  String get taskDeleted => 'काम हटाया गया';

  @override
  String taskStartsAt(String time) {
    return '$time बजे शुरू';
  }

  @override
  String get nothingPlanned => 'इस दिन कुछ तय नहीं';

  @override
  String activeCount(int count) {
    return '$count चालू';
  }

  @override
  String get addGoal => 'लक्ष्य जोड़ें';

  @override
  String get thisWeek => 'इस हफ़्ते';

  @override
  String doneOfPlanned(int done, int planned) {
    return '$planned में से $done';
  }

  @override
  String get checkInsDone => 'चेक-इन पूरे';

  @override
  String get noGoals => 'अभी कोई लक्ष्य नहीं';

  @override
  String get noGoalsBody => 'रोज़ करने के लिए एक छोटी सी चीज़ चुनें।';

  @override
  String streakDays(int count) {
    return '$count दिन की लय';
  }

  @override
  String moreThisWeek(int count) {
    return 'इस हफ़्ते $count और बाकी';
  }

  @override
  String get weekTargetMet => 'इस हफ़्ते पूरा';

  @override
  String everyDayLinked(String alarm) {
    return 'हर दिन · आपके $alarm अलार्म से जुड़ा';
  }

  @override
  String get everyDayLinkedAny => 'हर दिन · एक अलार्म से जुड़ा';

  @override
  String todayCountOf(int value, int target, String unit) {
    return 'आज · $target में से $value $unit';
  }

  @override
  String get daysDaily => 'रोज़';

  @override
  String get daysWeekdays => 'कामकाजी दिन';

  @override
  String daysPerWeek(int count) {
    return 'हफ़्ते में $count दिन';
  }

  @override
  String reminderAt(String time) {
    return '$time बजे रिमाइंडर';
  }

  @override
  String weeklyDone(int target, int done) {
    return 'हफ़्ते में $target दिन · $done पूरे';
  }

  @override
  String addOne(String unit) {
    return '1 $unit';
  }

  @override
  String get newGoal => 'नया लक्ष्य';

  @override
  String get editGoal => 'लक्ष्य बदलें';

  @override
  String get whatsYourGoal => 'आपका लक्ष्य क्या है?';

  @override
  String get goalType => 'प्रकार';

  @override
  String get dailyHabit => 'रोज़ की आदत';

  @override
  String get weeklyTarget => 'हफ़्ते का लक्ष्य';

  @override
  String get oneTime => 'एक बार';

  @override
  String get whichDays => 'कौन से दिन';

  @override
  String get timesAWeek => 'हफ़्ते में कितनी बार';

  @override
  String get goalIcon => 'आइकन';

  @override
  String get off => 'बंद';

  @override
  String get trackStreak => 'मेरी लय गिनें';

  @override
  String get goalReminderInfo =>
      'रिमाइंडर में आपके लिए रोज़ का एक रिमाइंडर जुड़ जाता है।';

  @override
  String get saveGoal => 'लक्ष्य सेव करें';

  @override
  String get deleteGoal => 'लक्ष्य हटाएँ';

  @override
  String get goalDeleted => 'लक्ष्य हटाया गया';

  @override
  String countIt(int target, String unit) {
    return 'गिनें · $target $unit';
  }

  @override
  String onDate(String date) {
    return '$date को';
  }

  @override
  String get completed => 'पूरा हुआ';

  @override
  String get decrease => 'कम करें';

  @override
  String get increase => 'बढ़ाएँ';

  @override
  String onOffCount(int on, int off) {
    return '$on चालू · $off बंद';
  }

  @override
  String get addLocationAlarm => 'लोकेशन अलार्म जोड़ें';

  @override
  String get watchingLocation => 'आपकी लोकेशन देखी जा रही है';

  @override
  String get yourPlaces => 'आपकी जगहें';

  @override
  String distanceAway(String distance) {
    return '$distance दूर';
  }

  @override
  String rangToday(String time) {
    return 'आज $time बजा';
  }

  @override
  String get locationTip =>
      'मैप पर कोई जगह चुनें, जैसे आपका बस स्टॉप। पहुँचने पर यह एक बार बजेगा, फिर अपने आप बंद हो जाएगा।';

  @override
  String get locationAlarmDeleted => 'लोकेशन अलार्म हटाया गया';

  @override
  String get useMyLocation => 'मेरी लोकेशन इस्तेमाल करें';

  @override
  String get saveLocationAlarm => 'लोकेशन अलार्म सेव करें';

  @override
  String get pinnedPlace => 'चुनी हुई जगह';

  @override
  String get alwaysLocationTitle => 'ऐप बंद होने पर भी बजे';

  @override
  String get notNow => 'अभी नहीं';

  @override
  String get locationDenied =>
      'Its Time के लिए लोकेशन बंद है। लोकेशन अलार्म के लिए सेटिंग में इसे चालू करें।';

  @override
  String locationAlarmAt(String time) {
    return 'लोकेशन अलार्म · $time';
  }

  @override
  String get locationAlarmOnNotif => 'एक लोकेशन अलार्म चालू है';

  @override
  String metres(String value) {
    return '$value मी';
  }

  @override
  String kilometres(String value) {
    return '$value किमी';
  }

  @override
  String aboutMinutes(int n) {
    return 'लगभग $n मिनट';
  }

  @override
  String ringsWhenAway(String radius) {
    return '$radius दूर रहने पर बजेगा। आप आराम करें।';
  }

  @override
  String ringsAtRadius(String radius) {
    return '$radius पर बजेगा';
  }

  @override
  String get liveOn => 'चालू';

  @override
  String get openMap => 'मैप खोलें';

  @override
  String get stopTracking => 'ट्रैकिंग बंद करें';

  @override
  String get stopwatchRunning => 'स्टॉपवॉच चल रही है';

  @override
  String get stopwatchPaused => 'स्टॉपवॉच रुकी है';

  @override
  String get turnOffToday => 'आज के लिए बंद करें';

  @override
  String get everyDay => 'हर दिन';

  @override
  String get nextAlarmIn => 'अगला अलार्म बजने में';

  @override
  String get noAlarmsOn => 'कोई अलार्म चालू नहीं';

  @override
  String get todayOnly => 'सिर्फ़ आज';

  @override
  String get alarmSwipeTip =>
      'सुझाव: अलार्म हटाने के लिए उसे बाईं ओर स्वाइप करें';

  @override
  String get alarmDeleted => 'अलार्म हटाया गया';

  @override
  String alarmSetFor(String time, String left) {
    return '$time का अलार्म लगा, $left में';
  }

  @override
  String get newAlarm => 'नया अलार्म';

  @override
  String get editAlarm => 'अलार्म बदलें';

  @override
  String ringsInText(String left) {
    return '$left में बजेगा';
  }

  @override
  String get fieldLabel => 'नाम';

  @override
  String get sound => 'आवाज़';

  @override
  String get vibrate => 'वाइब्रेट';

  @override
  String get previewAlarm => 'अलार्म सुनें';

  @override
  String get defaultSound => 'डिफ़ॉल्ट आवाज़';

  @override
  String get alarmSound => 'अलार्म की आवाज़';

  @override
  String get doneAction => 'हो गया';

  @override
  String get yourMusicSelected => 'आपका संगीत · चुना गया';

  @override
  String get builtInToneSelected => 'ऐप की टोन · चुनी गई';

  @override
  String fromYourPhone(String length) {
    return 'आपके फ़ोन से · $length';
  }

  @override
  String get fromYourPhonePlain => 'आपके फ़ोन से';

  @override
  String get startFromBestPart => 'सबसे अच्छे हिस्से से शुरू करें';

  @override
  String get volume => 'वॉल्यूम';

  @override
  String get yourMusic => 'आपका संगीत';

  @override
  String get chooseFromMusic => 'अपने संगीत से चुनें';

  @override
  String get musicFormats => 'MP3, M4A, WAV या आपके फ़ोन का कोई भी गाना';

  @override
  String songStartsAt(String length, String start) {
    return '$length · $start से शुरू';
  }

  @override
  String songRecentlyUsed(String length) {
    return '$length · हाल ही में इस्तेमाल';
  }

  @override
  String get recentlyUsed => 'हाल ही में इस्तेमाल';

  @override
  String get builtInTones => 'ऐप की टोन';

  @override
  String get toneMorningBreeze => 'सुबह की हवा';

  @override
  String get toneSoftBells => 'हल्की घंटियाँ';

  @override
  String get toneClassicBeep => 'क्लासिक बीप';

  @override
  String get toneCalm => 'शांत';

  @override
  String get toneGentle => 'हल्की';

  @override
  String get toneLoud => 'तेज़';

  @override
  String get getLouderSlowly => 'धीरे-धीरे तेज़ हो';

  @override
  String get play => 'चलाएँ';

  @override
  String get songNotAdded => 'यह गाना नहीं जुड़ सका';

  @override
  String get chooseSong => 'गाना चुनें';

  @override
  String get searchSongs => 'गाने खोजें';

  @override
  String get noSongsOnPhone => 'इस फ़ोन पर कोई गाना नहीं';

  @override
  String get noMatchingSongs => 'कोई मिलता गाना नहीं';

  @override
  String get musicAccessTitle => 'अपने संगीत तक पहुँच दें';

  @override
  String get musicAccessBody =>
      'जागने के लिए अपने फ़ोन का कोई भी गाना चुनें। यह इसी फ़ोन पर रहता है।';

  @override
  String get browseFiles => 'इसके बजाय फ़ाइलें देखें';

  @override
  String get unknownArtist => 'अज्ञात कलाकार';

  @override
  String startPointAt(String time) {
    return 'शुरुआत, $time';
  }

  @override
  String get tapToChangeProfile => 'नाम या तस्वीर बदलने के लिए टैप करें';

  @override
  String get settingsProfile => 'प्रोफ़ाइल';

  @override
  String get settingsNotifications => 'सूचनाएँ';

  @override
  String get settingsAppearance => 'रूप';

  @override
  String get settingsMore => 'और';

  @override
  String get settingName => 'नाम';

  @override
  String get profilePicture => 'प्रोफ़ाइल तस्वीर';

  @override
  String get notificationsSub => 'रिमाइंडर, लक्ष्य और सुझाव';

  @override
  String get reminderAlerts => 'रिमाइंडर अलर्ट';

  @override
  String get goalNudges => 'लक्ष्य याद-दहानी';

  @override
  String get theme => 'थीम';

  @override
  String get themeLight => 'लाइट';

  @override
  String get themeDark => 'डार्क';

  @override
  String get themeAuto => 'ऑटो';

  @override
  String get helpAndFeedback => 'मदद और सुझाव';

  @override
  String get rateApp => 'It\'s Time को रेट करें';

  @override
  String get privacyPolicy => 'गोपनीयता नीति';

  @override
  String appVersion(String version) {
    return 'It\'s Time · संस्करण $version';
  }

  @override
  String get notifPausedNote =>
      'रिमाइंडर और लक्ष्य याद-दहानी रुकी हुई हैं। अलार्म फिर भी बजेंगे, क्योंकि उन्हें आपने लगाया है।';

  @override
  String get notifOffInPhone => 'फ़ोन की सेटिंग में सूचनाएँ बंद हैं';

  @override
  String get yourPicture => 'आपकी तस्वीर';

  @override
  String get changePicture => 'तस्वीर बदलें';

  @override
  String get discardChangesTitle => 'बदलाव छोड़ दें?';

  @override
  String get discard => 'छोड़ें';

  @override
  String get keepEditing => 'बदलते रहें';

  @override
  String nextAlarmWithLabel(String label) {
    return 'अगला अलार्म · $label';
  }

  @override
  String get noAlarmSet => 'कोई अलार्म नहीं';

  @override
  String ringsWithin(String radius) {
    return '$radius के अंदर बजेगा';
  }

  @override
  String get addAPlace => 'जगह जोड़ें';

  @override
  String get streak => 'सिलसिला';

  @override
  String streakDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन',
      one: '1 दिन',
    );
    return '$_temp0';
  }

  @override
  String remindersLeft(int count) {
    return '$count बाकी';
  }

  @override
  String get noRemindersShort => 'कोई रिमाइंडर नहीं';

  @override
  String get tapToAddOne => 'जोड़ने के लिए टैप करें';

  @override
  String get weatherUnavailable => 'मौसम उपलब्ध नहीं';

  @override
  String get weatherClear => 'साफ़';

  @override
  String get weatherPartlyCloudy => 'आंशिक बादल';

  @override
  String get weatherCloudy => 'बादल';

  @override
  String get weatherFog => 'कोहरा';

  @override
  String get weatherDrizzle => 'बूंदाबांदी';

  @override
  String get weatherRain => 'बारिश';

  @override
  String get weatherSnow => 'बर्फ़';

  @override
  String get weatherStorm => 'आंधी-तूफ़ान';

  @override
  String get weatherWindy => 'तेज़ हवा';

  @override
  String weatherLine(String condition, int speed) {
    return '$condition · $speed किमी/घं';
  }

  @override
  String get live => 'लाइव';

  @override
  String get onTheWayTo => 'जा रहे हैं';

  @override
  String ringsAtRelax(String radius) {
    return '$radius पर बजेगा। आराम कीजिए।';
  }

  @override
  String get placeWork => 'ऑफ़िस';

  @override
  String get placeBusStop => 'बस स्टॉप';

  @override
  String get placeStation => 'स्टेशन';

  @override
  String get placeOther => 'अन्य';

  @override
  String get trackingNow => 'अभी ट्रैक हो रहा है';

  @override
  String get everyWeekday => 'हर कार्यदिवस';

  @override
  String reminderNote(String note) {
    return 'याद दिलाना: $note';
  }

  @override
  String rangOnDay(String day, String time) {
    return '$day, $time को बजा';
  }

  @override
  String onArrivalWithin(String radius) {
    return 'पहुँचने पर · $radius के अंदर';
  }

  @override
  String whenLeaveWithin(String radius) {
    return 'निकलने पर · $radius के अंदर';
  }

  @override
  String get onArrivalWeekdays => 'पहुँचने पर · सोम से शुक्र';

  @override
  String get whenLeaveWeekdays => 'निकलने पर · सोम से शुक्र';

  @override
  String get stepFindPlace => 'जगह खोजें';

  @override
  String get stepConfirmAddress => 'पता पक्का करें';

  @override
  String get stepAlarmDetails => 'अलार्म की जानकारी';

  @override
  String get whereShouldItRing => 'कहाँ बजना चाहिए?';

  @override
  String get searchPlaceOrAddress => 'जगह या पता खोजें';

  @override
  String get currentLocation => 'मौजूदा जगह';

  @override
  String get useWhereIAm => 'जहाँ हूँ वहीं';

  @override
  String get pickOnMap => 'नक्शे पर चुनें';

  @override
  String get dropAPin => 'खुद पिन लगाएँ';

  @override
  String get recentPlaces => 'हाल के';

  @override
  String get dragMapTip => 'पिन हिलाने के लिए नक्शा खिसकाएँ';

  @override
  String get findingAddress => 'पता ढूँढ रहे हैं…';

  @override
  String get change => 'बदलें';

  @override
  String get confirmPlace => 'जगह पक्की करें';

  @override
  String get placeName => 'नाम';

  @override
  String get ringMe => 'मुझे बजाएँ';

  @override
  String get whenIArrive => 'पहुँचने पर';

  @override
  String get whenILeave => 'निकलने पर';

  @override
  String get withinLabel => 'दायरा';

  @override
  String get everyTime => 'हर बार';

  @override
  String get addANote => 'नोट जोड़ें';

  @override
  String get editLocationAlarm => 'लोकेशन अलार्म बदलें';

  @override
  String get deleteLocationAlarmTitle => 'यह लोकेशन अलार्म हटाएँ?';

  @override
  String get deleteLocationAlarmBody => 'यह जगह अब ट्रैक नहीं होगी।';

  @override
  String get locationAlarmSaved => 'लोकेशन अलार्म सेव हुआ';

  @override
  String get mapType => 'नक्शे का प्रकार';

  @override
  String get mapStandard => 'सामान्य';

  @override
  String get mapStandardSub => 'सड़कें और जगहें';

  @override
  String get mapSatellite => 'सैटेलाइट';

  @override
  String get mapSatelliteSub => 'ऊपर से असली तस्वीरें';

  @override
  String get mapTerrain => 'भू-भाग';

  @override
  String get mapTerrainSub => 'पहाड़ियाँ और ऊँचाई रेखाएँ';

  @override
  String get mapTransit => 'परिवहन';

  @override
  String get mapTransitSub => 'बस और ट्रेन लाइनें';

  @override
  String mapTypeChange(String type) {
    return 'नक्शे का प्रकार: $type। बदलें';
  }

  @override
  String get onTheMap => 'नक्शे पर';

  @override
  String get showMyPlaces => 'मेरी जगहें दिखाएँ';

  @override
  String get showMyPlacesSub => 'सारे लोकेशन अलार्म नक्शे पर';

  @override
  String get showRingCircles => 'घेरे दिखाएँ';

  @override
  String get showRingCirclesSub => 'हर अलार्म कितनी दूरी पर बजेगा';

  @override
  String get followMe => 'मेरे साथ चलें';

  @override
  String get followMeSub => 'नक्शा आप पर बीच में रखें';

  @override
  String get trackingLabel => 'ट्रैकिंग';

  @override
  String ringsHere(String radius) {
    return 'यहाँ बजेगा · $radius';
  }

  @override
  String get toGo => 'बाकी';

  @override
  String get aboutLabel => 'लगभग';

  @override
  String get arriveLabel => 'पहुँच';

  @override
  String minutesShort(int n) {
    return '$n मिनट';
  }

  @override
  String get batterySaverOn =>
      'बैटरी बचत चालू। पास आने पर हम ज़्यादा बार देखते हैं।';

  @override
  String get ringNow => 'अभी बजाएँ';

  @override
  String get almostThere => 'आप लगभग पहुँच गए!';

  @override
  String get youveLeft => 'आप निकल गए!';

  @override
  String getReadyToGetOff(String distance) {
    return '$distance दूर · उतरने की तैयारी करें';
  }

  @override
  String get dontForgetAnything => 'कुछ भूलना मत';

  @override
  String remindAtRadius(String radius) {
    return '$radius पर याद दिलाएँ';
  }

  @override
  String get imHereStopAlarm => 'पहुँच गया, अलार्म बंद करें';

  @override
  String get noPlacesFoundHint =>
      'कोई जगह नहीं मिली। पास की कोई मशहूर जगह आज़माएँ।';

  @override
  String get cantSearchNow => 'अभी खोज नहीं हो सकती। अपना कनेक्शन जाँचें।';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get clearSearch => 'साफ़ करें';

  @override
  String get needsLocationAccess => 'लोकेशन की अनुमति चाहिए';

  @override
  String get backgroundLocationBody =>
      'पहुँचने पर बजने के लिए It\'s Time को बैकग्राउंड में आपकी लोकेशन चाहिए। हम कभी नहीं सहेजते या साझा करते कि आप कहाँ जाते हैं।';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count नतीजे',
      one: '1 नतीजा',
    );
    return '$_temp0';
  }

  @override
  String get couldNotSave => 'सेव नहीं हो सका। कृपया फिर से कोशिश करें।';

  @override
  String get settingsBackupSupport => 'बैकअप और सहायता';

  @override
  String get cloudBackup => 'क्लाउड बैकअप';

  @override
  String get cloudBackupSub => 'अलार्म, रिमाइंडर और नोट्स ऑनलाइन सुरक्षित';

  @override
  String get supportId => 'सहायता ID';

  @override
  String get supportIdCopied =>
      'सहायता ID कॉपी हो गई। हमसे संपर्क करते समय इसे बताएं।';

  @override
  String get cloudBackupOffTitle => 'क्लाउड बैकअप बंद करें?';

  @override
  String get cloudBackupOffBody =>
      'आपकी ऑनलाइन कॉपी हटा दी जाएगी। सब कुछ इस फ़ोन पर रहेगा।';

  @override
  String get turnOff => 'बंद करें';

  @override
  String get cloudBackupOffFailed =>
      'बैकअप बंद नहीं हो सका। कनेक्शन जांचें और फिर से कोशिश करें।';
}
