// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appName => 'It\'s Time';

  @override
  String get tagline => '居場所がわかるアラーム';

  @override
  String get chooseLanguageTitle => '言語を選んでください';

  @override
  String get chooseLanguageBody => 'スマートフォンの言語を選びました。メニューからいつでも変更できます。';

  @override
  String get searchLanguages => '言語を検索';

  @override
  String get continueLabel => '続ける';

  @override
  String get onb1Title => 'ぴったりの時間に起きる';

  @override
  String get onb1Body => '数秒でアラームを設定。繰り返す曜日を選び、ワンタップでスヌーズ。';

  @override
  String get onb2Title => '降りる駅を逃さない';

  @override
  String get onb2Body => '地図で場所を選ぶだけ。近づいたら鳴らすので、移動中はのんびりできます。';

  @override
  String get onb3Title => '大切なことを忘れない';

  @override
  String get onb3Body => 'リマインダー、メモ、コンパス、ストップウォッチ。一日に必要なものをひとつに。';

  @override
  String get letsStart => 'はじめる';

  @override
  String stepOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String get skip => 'スキップ';

  @override
  String get back => '戻る';

  @override
  String stepLabel(int n, int total) {
    return 'ステップ $n / $total';
  }

  @override
  String get nameTitle => '何とお呼びしましょう？';

  @override
  String get nameBody => 'ホームであいさつするときに使います。いつでも変更できます。';

  @override
  String get yourName => 'お名前';

  @override
  String nameCounter(int count) {
    return '$count/24';
  }

  @override
  String get namePrivacy => 'このスマートフォンにだけ保存されます。アカウント、電話番号、メールは不要です。';

  @override
  String get previewOnHome => 'ホームでのプレビュー';

  @override
  String get avatarTitle => '目覚めの相棒を選ぼう';

  @override
  String get avatarBody => '相棒を選ぶか、自分の写真を追加してください。いつでも変更できます。';

  @override
  String get photo => '写真';

  @override
  String get addPhoto => '写真を追加';

  @override
  String get photoPrivacy => '写真はこのスマートフォンにだけ保存されます。';

  @override
  String get takePhoto => '写真を撮る';

  @override
  String get takePhotoSub => 'カメラを使う';

  @override
  String get chooseGallery => 'ギャラリーから選ぶ';

  @override
  String get chooseGallerySub => '保存済みの写真を選ぶ';

  @override
  String get removePicture => '画像を削除';

  @override
  String get removePictureSub => '頭文字に戻す';

  @override
  String get cancel => 'キャンセル';

  @override
  String get buddyOwl => 'フクロウ';

  @override
  String get buddyRooster => 'ニワトリ';

  @override
  String get buddyCat => 'ネコ';

  @override
  String get buddyDog => 'イヌ';

  @override
  String get buddyFox => 'キツネ';

  @override
  String get buddyPanda => 'パンダ';

  @override
  String get buddyBunny => 'ウサギ';

  @override
  String get buddyPenguin => 'ペンギン';

  @override
  String get buddyLion => 'ライオン';

  @override
  String get buddyFrog => 'カエル';

  @override
  String get buddyKoala => 'コアラ';

  @override
  String get permTitle => '2つの許可をお願いします';

  @override
  String get permBody => 'アラームを鳴らし、画面をオンにするためです。設定からいつでも変更できます。';

  @override
  String get permNotifTitle => '通知';

  @override
  String get permNotifBody => 'アラームとリマインダーを鳴らし、ロック画面に表示するために必要です。';

  @override
  String get allow => '許可';

  @override
  String get permLocTitle => '位置情報';

  @override
  String get permLocBody => '位置アラームにのみ、オンのときだけ使います。';

  @override
  String get allowWhileInUse => '使用中のみ許可';

  @override
  String get doLater => 'あとで設定する';

  @override
  String get allowed => '許可済み';

  @override
  String get photoPermissionDenied => '許可がオフです。写真を追加するには設定でオンにしてください。';

  @override
  String get openSettings => '設定を開く';

  @override
  String get goodMorning => 'おはようございます';

  @override
  String get goodAfternoon => 'こんにちは';

  @override
  String get goodEvening => 'こんばんは';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting、$nameさん';
  }

  @override
  String stepsDone(int done, int total) {
    return '$done / $total';
  }

  @override
  String get gsLocationSub => '降りる駅に着いたら鳴ります';

  @override
  String get tools => 'ツール';

  @override
  String get compass => 'コンパス';

  @override
  String get stopwatch => 'ストップウォッチ';

  @override
  String get menu => 'メニュー';

  @override
  String get home => 'ホーム';

  @override
  String get alarms => 'アラーム';

  @override
  String get reminders => 'リマインダー';

  @override
  String get notes => 'メモ';

  @override
  String get addAlarm => 'アラームを追加';

  @override
  String get comingSoon => '近日公開';

  @override
  String get drawerSettings => '設定';

  @override
  String get language => '言語';

  @override
  String get appLanguage => 'アプリの言語';

  @override
  String phoneLanguage(String language) {
    return '端末の言語：$language';
  }

  @override
  String get noLanguagesFound => '言語が見つかりません';

  @override
  String get save => '保存';

  @override
  String get langNameEn => '英語';

  @override
  String get langNameEs => 'スペイン語';

  @override
  String get langNamePt => 'ポルトガル語';

  @override
  String get langNameFr => 'フランス語';

  @override
  String get langNameHi => 'ヒンディー語';

  @override
  String get langNameGu => 'グジャラート語';

  @override
  String get langNameJa => '日本語';

  @override
  String get langNameDe => 'ドイツ語';

  @override
  String get langNameRu => 'ロシア語';

  @override
  String get nextAlarm => '次のアラーム';

  @override
  String get snooze => 'スヌーズ';

  @override
  String get stop => '停止';

  @override
  String ringsIn(int h, int m) {
    return '$h時間$m分後に鳴ります';
  }

  @override
  String snoozeFor(int minutes) {
    return 'スヌーズ $minutes分';
  }

  @override
  String get defaultAlarmLabel => '起床';

  @override
  String get timeAm => '午前';

  @override
  String get timePm => '午後';

  @override
  String get clock24Suffix => '';

  @override
  String get today => '今日';

  @override
  String get tomorrow => '明日';

  @override
  String get yesterday => '昨日';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件のメモ',
    );
    return '$_temp0';
  }

  @override
  String get killWarningTitle => 'It\'s Time が終了しました';

  @override
  String get killWarningBody => 'アラームが時間通りに鳴るよう、アプリをもう一度開いてください。';

  @override
  String get alarmNotifBody => 'タップして停止またはスヌーズ';

  @override
  String get reminderNotifTitle => 'リマインダー';

  @override
  String get markDone => '完了にする';

  @override
  String get planYourDay => '今日の予定';

  @override
  String get locationAlarms => '位置アラーム';

  @override
  String get goals => '目標';

  @override
  String get editProfile => 'プロフィールを編集';

  @override
  String editProfileFor(String name) {
    return 'プロフィールを編集、$name';
  }

  @override
  String get closeMenu => 'メニューを閉じる';

  @override
  String get newNote => '新しいメモ';

  @override
  String get searchNotes => 'メモを検索';

  @override
  String get filterAll => 'すべて';

  @override
  String get pinned => '固定済み';

  @override
  String get noNotesYet => 'メモはまだありません';

  @override
  String get noNotesBody => 'リストやアイデア、予定をメモしましょう。';

  @override
  String noNotesMatch(String query) {
    return '「$query」に一致するメモはありません';
  }

  @override
  String get noPinnedNotes => '固定したメモはありません。メモを長押しして固定できます。';

  @override
  String get note => 'メモ';

  @override
  String get pin => '固定';

  @override
  String get unpin => '固定を解除';

  @override
  String get deleteNote => 'メモを削除';

  @override
  String get noteDeleted => 'メモを削除しました';

  @override
  String get undo => '元に戻す';

  @override
  String get titleHint => 'タイトル';

  @override
  String get startTyping => '入力を開始';

  @override
  String editedToday(String time) {
    return '今日 $time に編集';
  }

  @override
  String editedYesterday(String time) {
    return '昨日 $time に編集';
  }

  @override
  String editedOn(String date, String time) {
    return '$date $time に編集';
  }

  @override
  String get savedAutomatically => '自動保存済み';

  @override
  String get saving => '保存中…';

  @override
  String get colorBlue => '青';

  @override
  String get colorPlain => '無地';

  @override
  String get delete => '削除';

  @override
  String get dirN => '北';

  @override
  String get dirNE => '北東';

  @override
  String get dirE => '東';

  @override
  String get dirSE => '南東';

  @override
  String get dirS => '南';

  @override
  String get dirSW => '南西';

  @override
  String get dirW => '西';

  @override
  String get dirNW => '北西';

  @override
  String compassDialLabel(String direction, int degrees) {
    return 'コンパスは$direction、$degrees度';
  }

  @override
  String get location => '現在地';

  @override
  String get accuracy => '精度';

  @override
  String get accuracyHigh => '高';

  @override
  String get accuracyMedium => '中';

  @override
  String get accuracyLow => '低';

  @override
  String get allowLocation => '位置情報を許可';

  @override
  String get compassTip => 'スマホを水平に持ってください。8の字に動かすと補正できます。';

  @override
  String get noCompassTitle => 'このスマホにはコンパスがありません';

  @override
  String get noCompassBody => 'このスマホにはコンパスに必要なセンサーがありません。';

  @override
  String get readyWhenYouAre => '準備OK';

  @override
  String lapCurrent(int n, String time) {
    return 'ラップ $n · $time';
  }

  @override
  String lapN(int n) {
    return 'ラップ $n';
  }

  @override
  String get lap => 'ラップ';

  @override
  String get start => 'スタート';

  @override
  String get pause => '一時停止';

  @override
  String get resume => '再開';

  @override
  String get reset => 'リセット';

  @override
  String get fastest => '最速';

  @override
  String get slowest => '最遅';

  @override
  String get stopwatchTip => '計測中にラップをタップすると各ラップを記録します。アプリを離れたり閉じたりしても計測は続きます。';

  @override
  String get stopwatchAtZero => 'ストップウォッチは0';

  @override
  String stopwatchRunningLabel(String time) {
    return 'ストップウォッチ計測中、$time';
  }

  @override
  String stopwatchPausedLabel(String time) {
    return 'ストップウォッチ一時停止中、$time';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count時間',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count分',
    );
    return '$_temp0';
  }

  @override
  String secondsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count秒',
    );
    return '$_temp0';
  }

  @override
  String get quickAdd => 'クイック追加';

  @override
  String get whatToAdd => '何を追加しますか？';

  @override
  String get close => '閉じる';

  @override
  String get alarm => 'アラーム';

  @override
  String get alarmSub => '決まった時刻に鳴る';

  @override
  String get reminder => 'リマインダー';

  @override
  String get reminderSub => 'ちょうどいい時に通知';

  @override
  String get locationAlarm => '位置アラーム';

  @override
  String get locationAlarmSub => '着いたら鳴る';

  @override
  String get noteSub => 'メモを残す';

  @override
  String get planner => 'プランナー';

  @override
  String upcomingCount(int count) {
    return '予定 $count 件';
  }

  @override
  String get tabUpcoming => '今後';

  @override
  String get tabDone => '完了';

  @override
  String get overdue => '期限切れ';

  @override
  String get later => 'それ以降';

  @override
  String dayTime(String day, String time) {
    return '$day $time';
  }

  @override
  String get repeatDaily => '毎日';

  @override
  String get repeatWeekly => '毎週';

  @override
  String get repeatOnce => '1回のみ';

  @override
  String get repeat => '繰り返し';

  @override
  String get noReminders => 'リマインダーはまだありません';

  @override
  String get noRemindersBody => '追加すると、時間どおりにお知らせします。';

  @override
  String get noDoneReminders => '完了したものはまだありません';

  @override
  String get addReminder => 'リマインダーを追加';

  @override
  String get markedDone => '完了にしました';

  @override
  String get markNotDone => '未完了に戻す';

  @override
  String get reminderDeleted => 'リマインダーを削除しました';

  @override
  String get newReminder => '新しいリマインダー';

  @override
  String get editReminder => 'リマインダーを編集';

  @override
  String get reminderWhat => '何をお知らせしますか？';

  @override
  String get details => '詳細';

  @override
  String get optional => '任意';

  @override
  String get when => 'いつ';

  @override
  String get pickDate => '日付を選ぶ';

  @override
  String get date => '日付';

  @override
  String get time => '時刻';

  @override
  String get saveReminder => 'リマインダーを保存';

  @override
  String get deleteReminder => 'リマインダーを削除';

  @override
  String get timePassed => 'この時刻は過ぎています。もっと後の時刻を選んでください。';

  @override
  String plannerSubtitle(String weekday, int done, int total) {
    return '$weekday · $total件中$done件完了';
  }

  @override
  String timeRange(String start, String end) {
    return '$start〜$end';
  }

  @override
  String stepsProgress(int done, int total) {
    return '$totalステップ中$done';
  }

  @override
  String unscheduledCount(int count) {
    return '時間未定 · $count';
  }

  @override
  String get tagHigh => '高';

  @override
  String get tagGoal => '目標';

  @override
  String get newTask => '新しいタスク';

  @override
  String get editTask => 'タスクを編集';

  @override
  String get addTask => 'タスクを追加';

  @override
  String get taskField => 'タスク';

  @override
  String get day => '日';

  @override
  String get starts => '開始';

  @override
  String get noTime => '時間なし';

  @override
  String get setTime => '時刻を設定';

  @override
  String durationMin(int minutes) {
    return '$minutes分';
  }

  @override
  String durationH(int hours) {
    return '$hours時間';
  }

  @override
  String durationHMin(int hours, int minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String get custom => 'カスタム';

  @override
  String get duration => '所要時間';

  @override
  String get priority => '優先度';

  @override
  String get priorityLow => '低';

  @override
  String get priorityMedium => '中';

  @override
  String get priorityHigh => '高';

  @override
  String get steps => 'ステップ';

  @override
  String get addStep => 'ステップを追加';

  @override
  String get partOfGoal => '目標の一部';

  @override
  String get none => 'なし';

  @override
  String get remindMe => '通知';

  @override
  String get remindAtStart => '開始時';

  @override
  String remindBefore(String duration) {
    return '$duration前';
  }

  @override
  String get addToPlanner => 'プランナーに追加';

  @override
  String get saveChanges => '変更を保存';

  @override
  String get deleteTask => 'タスクを削除';

  @override
  String get taskDeleted => 'タスクを削除しました';

  @override
  String taskStartsAt(String time) {
    return '$timeに開始';
  }

  @override
  String get nothingPlanned => 'この日の予定はありません';

  @override
  String activeCount(int count) {
    return '$count件 進行中';
  }

  @override
  String get addGoal => '目標を追加';

  @override
  String get thisWeek => '今週';

  @override
  String doneOfPlanned(int done, int planned) {
    return '$planned中$done';
  }

  @override
  String get checkInsDone => 'チェックイン完了';

  @override
  String get noGoals => '目標はまだありません';

  @override
  String get noGoalsBody => '毎日できる小さなことを1つ選びましょう。';

  @override
  String streakDays(int count) {
    return '$count日連続';
  }

  @override
  String moreThisWeek(int count) {
    return '今週あと$count回';
  }

  @override
  String get weekTargetMet => '今週は達成';

  @override
  String everyDayLinked(String alarm) {
    return '毎日 · アラーム「$alarm」と連動';
  }

  @override
  String get everyDayLinkedAny => '毎日 · アラームと連動';

  @override
  String todayCountOf(int value, int target, String unit) {
    return '今日 · $target$unit中$value';
  }

  @override
  String get daysDaily => '毎日';

  @override
  String get daysWeekdays => '平日';

  @override
  String daysPerWeek(int count) {
    return '週$count日';
  }

  @override
  String reminderAt(String time) {
    return '$timeに通知';
  }

  @override
  String weeklyDone(int target, int done) {
    return '週$target日 · $done回完了';
  }

  @override
  String addOne(String unit) {
    return '1$unit';
  }

  @override
  String get newGoal => '新しい目標';

  @override
  String get editGoal => '目標を編集';

  @override
  String get whatsYourGoal => '目標は何ですか？';

  @override
  String get goalType => '種類';

  @override
  String get dailyHabit => '毎日の習慣';

  @override
  String get weeklyTarget => '週の目標';

  @override
  String get oneTime => '1回きり';

  @override
  String get whichDays => '曜日';

  @override
  String get timesAWeek => '週の回数';

  @override
  String get goalIcon => 'アイコン';

  @override
  String get off => 'オフ';

  @override
  String get trackStreak => '連続記録をつける';

  @override
  String get goalReminderInfo => '毎日のリマインダーがリマインダーに追加されます。';

  @override
  String get saveGoal => '目標を保存';

  @override
  String get deleteGoal => '目標を削除';

  @override
  String get goalDeleted => '目標を削除しました';

  @override
  String countIt(int target, String unit) {
    return '回数で記録 · $target$unit';
  }

  @override
  String onDate(String date) {
    return '$date';
  }

  @override
  String get completed => '達成';

  @override
  String get decrease => '減らす';

  @override
  String get increase => '増やす';

  @override
  String onOffCount(int on, int off) {
    return 'オン $on · オフ $off';
  }

  @override
  String get addLocationAlarm => '場所アラームを追加';

  @override
  String get watchingLocation => '現在地を確認中';

  @override
  String get yourPlaces => '登録した場所';

  @override
  String distanceAway(String distance) {
    return 'あと$distance';
  }

  @override
  String rangToday(String time) {
    return '今日 $timeに鳴りました';
  }

  @override
  String get locationTip => 'バス停など、地図で場所を選びましょう。到着すると1回鳴り、その後自動でオフになります。';

  @override
  String get locationAlarmDeleted => '場所アラームを削除しました';

  @override
  String get useMyLocation => '現在地を使う';

  @override
  String get saveLocationAlarm => '場所アラームを保存';

  @override
  String get pinnedPlace => '選んだ場所';

  @override
  String get alwaysLocationTitle => 'アプリを閉じても鳴らす';

  @override
  String get notNow => '後で';

  @override
  String get locationDenied => 'Its Timeの位置情報がオフです。場所アラームを使うには設定でオンにしてください。';

  @override
  String locationAlarmAt(String time) {
    return '場所アラーム · $time';
  }

  @override
  String get locationAlarmOnNotif => '場所アラームがオンです';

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
    return '約$n分';
  }

  @override
  String ringsWhenAway(String radius) {
    return 'あと$radiusで鳴ります。ゆっくりどうぞ。';
  }

  @override
  String ringsAtRadius(String radius) {
    return '$radiusで鳴ります';
  }

  @override
  String get liveOn => 'オン';

  @override
  String get openMap => '地図を開く';

  @override
  String get stopTracking => '追跡を停止';

  @override
  String get stopwatchRunning => 'ストップウォッチ計測中';

  @override
  String get stopwatchPaused => 'ストップウォッチ一時停止中';

  @override
  String get turnOffToday => '今日はオフにする';

  @override
  String get everyDay => '毎日';

  @override
  String get nextAlarmIn => '次のアラームまで';

  @override
  String get noAlarmsOn => 'オンのアラームはありません';

  @override
  String get todayOnly => '今日のみ';

  @override
  String get alarmSwipeTip => 'ヒント：アラームを左にスワイプすると削除できます';

  @override
  String get alarmDeleted => 'アラームを削除しました';

  @override
  String alarmSetFor(String time, String left) {
    return '$timeにアラームを設定しました（あと$left）';
  }

  @override
  String get newAlarm => '新しいアラーム';

  @override
  String get editAlarm => 'アラームを編集';

  @override
  String ringsInText(String left) {
    return 'あと$leftで鳴ります';
  }

  @override
  String get fieldLabel => 'ラベル';

  @override
  String get sound => 'サウンド';

  @override
  String get vibrate => 'バイブレーション';

  @override
  String get previewAlarm => 'アラームを試す';

  @override
  String get defaultSound => '標準のサウンド';

  @override
  String get alarmSound => 'アラームのサウンド';

  @override
  String get doneAction => '完了';

  @override
  String get yourMusicSelected => 'あなたの音楽 · 選択中';

  @override
  String get builtInToneSelected => '内蔵の音 · 選択中';

  @override
  String fromYourPhone(String length) {
    return '端末から · $length';
  }

  @override
  String get fromYourPhonePlain => '端末から';

  @override
  String get startFromBestPart => 'いちばんいい所から鳴らす';

  @override
  String get volume => '音量';

  @override
  String get yourMusic => 'あなたの音楽';

  @override
  String get chooseFromMusic => '音楽から選ぶ';

  @override
  String get musicFormats => 'MP3、M4A、WAV など端末内の曲';

  @override
  String songStartsAt(String length, String start) {
    return '$length · $startから';
  }

  @override
  String songRecentlyUsed(String length) {
    return '$length · 最近使用';
  }

  @override
  String get recentlyUsed => '最近使用';

  @override
  String get builtInTones => '内蔵の音';

  @override
  String get toneMorningBreeze => '朝のそよ風';

  @override
  String get toneSoftBells => 'やさしいベル';

  @override
  String get toneClassicBeep => 'クラシックビープ';

  @override
  String get toneCalm => 'おだやか';

  @override
  String get toneGentle => 'やさしい';

  @override
  String get toneLoud => '大きめ';

  @override
  String get getLouderSlowly => 'だんだん大きくする';

  @override
  String get play => '再生';

  @override
  String get songNotAdded => 'この曲を追加できませんでした';

  @override
  String get chooseSong => '曲を選ぶ';

  @override
  String get searchSongs => '曲を検索';

  @override
  String get noSongsOnPhone => 'この端末に曲がありません';

  @override
  String get noMatchingSongs => '一致する曲がありません';

  @override
  String get musicAccessTitle => '音楽へのアクセスを許可';

  @override
  String get musicAccessBody => '端末内の好きな曲で目覚めましょう。曲は端末の外に出ません。';

  @override
  String get browseFiles => 'ファイルから選ぶ';

  @override
  String get unknownArtist => '不明なアーティスト';

  @override
  String startPointAt(String time) {
    return '開始位置、$time';
  }

  @override
  String get tapToChangeProfile => 'タップして名前や写真を変更';

  @override
  String get settingsProfile => 'プロフィール';

  @override
  String get settingsNotifications => '通知';

  @override
  String get settingsAppearance => '外観';

  @override
  String get settingsMore => 'その他';

  @override
  String get settingName => '名前';

  @override
  String get profilePicture => 'プロフィール写真';

  @override
  String get notificationsSub => 'リマインダー、目標、ヒント';

  @override
  String get reminderAlerts => 'リマインダー通知';

  @override
  String get goalNudges => '目標のリマインド';

  @override
  String get theme => 'テーマ';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get themeAuto => '自動';

  @override
  String get helpAndFeedback => 'ヘルプとフィードバック';

  @override
  String get rateApp => 'It\'s Time を評価';

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String appVersion(String version) {
    return 'It\'s Time · バージョン $version';
  }

  @override
  String get notifPausedNote =>
      'リマインダーと目標のリマインドは一時停止中です。アラームはあなたが設定したものなので、引き続き鳴ります。';

  @override
  String get notifOffInPhone => 'スマートフォンの設定で通知がオフになっています';

  @override
  String get yourPicture => 'あなたの写真';

  @override
  String get changePicture => '写真を変更';

  @override
  String get discardChangesTitle => '変更を破棄しますか？';

  @override
  String get discard => '破棄';

  @override
  String get keepEditing => '編集を続ける';

  @override
  String nextAlarmWithLabel(String label) {
    return '次のアラーム · $label';
  }

  @override
  String get noAlarmSet => 'アラーム未設定';

  @override
  String ringsWithin(String radius) {
    return '$radius以内で鳴ります';
  }

  @override
  String get addAPlace => '場所を追加';

  @override
  String get streak => '連続記録';

  @override
  String streakDayCount(int count) {
    return '$count日';
  }

  @override
  String remindersLeft(int count) {
    return '残り$count件';
  }

  @override
  String get noRemindersShort => 'リマインダーなし';

  @override
  String get tapToAddOne => 'タップして追加';

  @override
  String get weatherUnavailable => '天気を取得できません';

  @override
  String get weatherClear => '晴れ';

  @override
  String get weatherPartlyCloudy => '晴れ時々曇り';

  @override
  String get weatherCloudy => '曇り';

  @override
  String get weatherFog => '霧';

  @override
  String get weatherDrizzle => '霧雨';

  @override
  String get weatherRain => '雨';

  @override
  String get weatherSnow => '雪';

  @override
  String get weatherStorm => '雷雨';

  @override
  String get weatherWindy => '風が強い';

  @override
  String weatherLine(String condition, int speed) {
    return '$condition · 風速$speed km/h';
  }

  @override
  String get live => 'ライブ';

  @override
  String get onTheWayTo => '向かっている場所';

  @override
  String ringsAtRelax(String radius) {
    return '$radiusで鳴ります。ゆっくりどうぞ。';
  }

  @override
  String get placeWork => '職場';

  @override
  String get placeBusStop => 'バス停';

  @override
  String get placeStation => '駅';

  @override
  String get placeOther => 'その他';

  @override
  String get trackingNow => '追跡中';

  @override
  String get everyWeekday => '平日毎日';

  @override
  String reminderNote(String note) {
    return 'メモ：$note';
  }

  @override
  String rangOnDay(String day, String time) {
    return '$day $timeに鳴りました';
  }

  @override
  String onArrivalWithin(String radius) {
    return '到着時・$radius以内';
  }

  @override
  String whenLeaveWithin(String radius) {
    return '出発時・$radius以内';
  }

  @override
  String get onArrivalWeekdays => '到着時・月〜金';

  @override
  String get whenLeaveWeekdays => '出発時・月〜金';

  @override
  String get stepFindPlace => '場所を探す';

  @override
  String get stepConfirmAddress => '住所を確認';

  @override
  String get stepAlarmDetails => 'アラームの詳細';

  @override
  String get whereShouldItRing => 'どこで鳴らしますか？';

  @override
  String get searchPlaceOrAddress => '場所や住所を検索';

  @override
  String get currentLocation => '現在地';

  @override
  String get useWhereIAm => '今いる場所';

  @override
  String get pickOnMap => '地図で選ぶ';

  @override
  String get dropAPin => '自分でピンを置く';

  @override
  String get recentPlaces => '最近';

  @override
  String get dragMapTip => '地図を動かしてピンを移動';

  @override
  String get findingAddress => '住所を検索中…';

  @override
  String get change => '変更';

  @override
  String get confirmPlace => 'この場所にする';

  @override
  String get placeName => '名前';

  @override
  String get ringMe => '鳴らすタイミング';

  @override
  String get whenIArrive => '着いたとき';

  @override
  String get whenILeave => '出るとき';

  @override
  String get withinLabel => '範囲';

  @override
  String get everyTime => '毎回';

  @override
  String get addANote => 'メモを追加';

  @override
  String get editLocationAlarm => '場所アラームを編集';

  @override
  String get deleteLocationAlarmTitle => 'この場所アラームを削除しますか？';

  @override
  String get deleteLocationAlarmBody => 'この場所の見守りを終了します。';

  @override
  String get locationAlarmSaved => '場所アラームを保存しました';

  @override
  String get mapType => '地図の種類';

  @override
  String get mapStandard => '標準';

  @override
  String get mapStandardSub => '道路と場所';

  @override
  String get mapSatellite => '航空写真';

  @override
  String get mapSatelliteSub => '上空からの実写';

  @override
  String get mapTerrain => '地形';

  @override
  String get mapTerrainSub => '起伏と等高線';

  @override
  String get mapTransit => '交通機関';

  @override
  String get mapTransitSub => 'バスと鉄道の路線';

  @override
  String mapTypeChange(String type) {
    return '地図の種類：$type。変更';
  }

  @override
  String get onTheMap => '地図に表示';

  @override
  String get showMyPlaces => '自分の場所を表示';

  @override
  String get showMyPlacesSub => 'すべての場所アラームを地図に';

  @override
  String get showRingCircles => '範囲の円を表示';

  @override
  String get showRingCirclesSub => 'それぞれが鳴る距離';

  @override
  String get followMe => '自分を追従';

  @override
  String get followMeSub => '地図の中心を自分に保つ';

  @override
  String get trackingLabel => '追跡中';

  @override
  String ringsHere(String radius) {
    return 'ここで鳴る・$radius';
  }

  @override
  String get toGo => '残り';

  @override
  String get aboutLabel => '約';

  @override
  String get arriveLabel => '到着';

  @override
  String minutesShort(int n) {
    return '$n分';
  }

  @override
  String get batterySaverOn => '省電力オン。近づくほど頻繁に確認します。';

  @override
  String get ringNow => '今すぐ鳴らす';

  @override
  String get almostThere => 'もうすぐ到着！';

  @override
  String get youveLeft => '出発しました！';

  @override
  String getReadyToGetOff(String distance) {
    return 'あと$distance・降りる準備を';
  }

  @override
  String get dontForgetAnything => '忘れ物はありませんか';

  @override
  String remindAtRadius(String radius) {
    return '$radiusで再通知';
  }

  @override
  String get imHereStopAlarm => '着いた、アラームを止める';

  @override
  String get noPlacesFoundHint => '見つかりません。近くの目印で試してください。';

  @override
  String get cantSearchNow => '今は検索できません。接続を確認してください。';

  @override
  String get retry => '再試行';

  @override
  String get clearSearch => 'クリア';

  @override
  String get needsLocationAccess => '位置情報の許可が必要';

  @override
  String get backgroundLocationBody =>
      '到着時に鳴らすため、It\'s Time はバックグラウンドで位置情報を使います。行き先を保存・共有することはありません。';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件',
    );
    return '$_temp0';
  }

  @override
  String get couldNotSave => '保存できませんでした。もう一度お試しください。';

  @override
  String get settingsBackupSupport => 'バックアップとサポート';

  @override
  String get cloudBackup => 'クラウドバックアップ';

  @override
  String get cloudBackupSub => 'アラーム・リマインダー・メモをオンラインで安全に保管';

  @override
  String get supportId => 'サポートID';

  @override
  String get supportIdCopied => 'サポートIDをコピーしました。お問い合わせの際にお伝えください。';

  @override
  String get cloudBackupOffTitle => 'クラウドバックアップをオフにしますか？';

  @override
  String get cloudBackupOffBody => 'オンラインのコピーは削除されます。この端末のデータはそのまま残ります。';

  @override
  String get turnOff => 'オフにする';

  @override
  String get cloudBackupOffFailed => 'バックアップをオフにできませんでした。接続を確認してもう一度お試しください。';
}
