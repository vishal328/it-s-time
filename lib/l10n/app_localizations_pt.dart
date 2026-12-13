// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appName => 'It\'s Time';

  @override
  String get tagline => 'Alarmes que sabem onde você está';

  @override
  String get chooseLanguageTitle => 'Escolha seu idioma';

  @override
  String get chooseLanguageBody =>
      'Escolhemos o idioma do seu telefone. Você pode mudar a qualquer momento no menu.';

  @override
  String get searchLanguages => 'Pesquisar idiomas';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get onb1Title => 'Acorde na hora certa';

  @override
  String get onb1Body =>
      'Crie alarmes em segundos, escolha os dias de repetição e adie com um toque.';

  @override
  String get onb2Title => 'Nunca perca seu ponto';

  @override
  String get onb2Body =>
      'Escolha um lugar no mapa. Vamos tocar quando você estiver perto, para você relaxar no caminho.';

  @override
  String get onb3Title => 'Lembre o que importa';

  @override
  String get onb3Body =>
      'Lembretes, notas, uma bússola e um cronômetro. Tudo para o seu dia em um só lugar.';

  @override
  String get letsStart => 'Vamos começar';

  @override
  String stepOf(int current, int total) {
    return '$current de $total';
  }

  @override
  String get skip => 'Pular';

  @override
  String get back => 'Voltar';

  @override
  String stepLabel(int n, int total) {
    return 'PASSO $n DE $total';
  }

  @override
  String get nameTitle => 'Como devemos te chamar?';

  @override
  String get nameBody =>
      'Usamos para te cumprimentar na Início. Você pode mudar a qualquer momento.';

  @override
  String get yourName => 'Seu nome';

  @override
  String nameCounter(int count) {
    return '$count/24';
  }

  @override
  String get namePrivacy =>
      'Fica no seu telefone. Sem conta, número de telefone ou e-mail.';

  @override
  String get previewOnHome => 'Prévia na Início';

  @override
  String get avatarTitle => 'Escolha seu parceiro de despertar';

  @override
  String get avatarBody =>
      'Escolha um parceiro ou adicione sua própria foto. Você pode mudar a qualquer momento.';

  @override
  String get photo => 'Foto';

  @override
  String get addPhoto => 'Adicionar uma foto';

  @override
  String get photoPrivacy => 'Sua foto fica neste telefone.';

  @override
  String get takePhoto => 'Tirar uma foto';

  @override
  String get takePhotoSub => 'Usar a câmera';

  @override
  String get chooseGallery => 'Escolher da galeria';

  @override
  String get chooseGallerySub => 'Escolha uma foto que você já tem';

  @override
  String get removePicture => 'Remover imagem';

  @override
  String get removePictureSub => 'Voltar à sua inicial';

  @override
  String get cancel => 'Cancelar';

  @override
  String get buddyOwl => 'Coruja';

  @override
  String get buddyRooster => 'Galo';

  @override
  String get buddyCat => 'Gato';

  @override
  String get buddyDog => 'Cachorro';

  @override
  String get buddyFox => 'Raposa';

  @override
  String get buddyPanda => 'Panda';

  @override
  String get buddyBunny => 'Coelho';

  @override
  String get buddyPenguin => 'Pinguim';

  @override
  String get buddyLion => 'Leão';

  @override
  String get buddyFrog => 'Sapo';

  @override
  String get buddyKoala => 'Coala';

  @override
  String get permTitle => 'Duas permissões rápidas';

  @override
  String get permBody =>
      'Para que seus alarmes toquem e acendam a tela. Você pode mudar isso a qualquer momento em Ajustes.';

  @override
  String get permNotifTitle => 'Notificações';

  @override
  String get permNotifBody =>
      'Necessárias para que alarmes e lembretes toquem e apareçam na tela de bloqueio.';

  @override
  String get allow => 'Permitir';

  @override
  String get permLocTitle => 'Localização';

  @override
  String get permLocBody =>
      'Usada apenas para alarmes de localização, e só enquanto um estiver ativo.';

  @override
  String get allowWhileInUse => 'Permitir durante o uso';

  @override
  String get doLater => 'Farei isso depois';

  @override
  String get allowed => 'Permitido';

  @override
  String get photoPermissionDenied =>
      'A permissão está desativada. Ative em Ajustes para adicionar uma foto.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get goodMorning => 'Bom dia';

  @override
  String get goodAfternoon => 'Boa tarde';

  @override
  String get goodEvening => 'Boa noite';

  @override
  String greetingWithName(String greeting, String name) {
    return '$greeting, $name';
  }

  @override
  String stepsDone(int done, int total) {
    return '$done de $total';
  }

  @override
  String get gsLocationSub => 'Toca quando você chegar ao seu ponto';

  @override
  String get tools => 'Ferramentas';

  @override
  String get compass => 'Bússola';

  @override
  String get stopwatch => 'Cronômetro';

  @override
  String get menu => 'Menu';

  @override
  String get home => 'Início';

  @override
  String get alarms => 'Alarmes';

  @override
  String get reminders => 'Lembretes';

  @override
  String get notes => 'Notas';

  @override
  String get addAlarm => 'Adicionar alarme';

  @override
  String get comingSoon => 'Em breve';

  @override
  String get drawerSettings => 'Ajustes';

  @override
  String get language => 'Idioma';

  @override
  String get appLanguage => 'Idioma do app';

  @override
  String phoneLanguage(String language) {
    return 'Idioma do telefone: $language';
  }

  @override
  String get noLanguagesFound => 'Nenhum idioma encontrado';

  @override
  String get save => 'Salvar';

  @override
  String get langNameEn => 'inglês';

  @override
  String get langNameEs => 'espanhol';

  @override
  String get langNamePt => 'português';

  @override
  String get langNameFr => 'francês';

  @override
  String get langNameHi => 'hindi';

  @override
  String get langNameGu => 'guzerate';

  @override
  String get langNameJa => 'japonês';

  @override
  String get langNameDe => 'alemão';

  @override
  String get langNameRu => 'russo';

  @override
  String get nextAlarm => 'Próximo alarme';

  @override
  String get snooze => 'Soneca';

  @override
  String get stop => 'Parar';

  @override
  String ringsIn(int h, int m) {
    return 'Toca em $h h $m min';
  }

  @override
  String snoozeFor(int minutes) {
    return 'Soneca de $minutes min';
  }

  @override
  String get defaultAlarmLabel => 'Acordar';

  @override
  String get timeAm => 'AM';

  @override
  String get timePm => 'PM';

  @override
  String get clock24Suffix => '';

  @override
  String get today => 'Hoje';

  @override
  String get tomorrow => 'Amanhã';

  @override
  String get yesterday => 'Ontem';

  @override
  String notesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas',
      one: '1 nota',
    );
    return '$_temp0';
  }

  @override
  String get killWarningTitle => 'O It\'s Time foi fechado';

  @override
  String get killWarningBody =>
      'Abra o app de novo para que seus alarmes toquem na hora.';

  @override
  String get alarmNotifBody => 'Toque para parar ou adiar';

  @override
  String get reminderNotifTitle => 'Lembrete';

  @override
  String get markDone => 'Marcar como feito';

  @override
  String get planYourDay => 'Planeje seu dia';

  @override
  String get locationAlarms => 'Alarmes por local';

  @override
  String get goals => 'Metas';

  @override
  String get editProfile => 'Editar perfil';

  @override
  String editProfileFor(String name) {
    return 'Editar perfil, $name';
  }

  @override
  String get closeMenu => 'Fechar menu';

  @override
  String get newNote => 'Nova nota';

  @override
  String get searchNotes => 'Buscar notas';

  @override
  String get filterAll => 'Todas';

  @override
  String get pinned => 'Fixadas';

  @override
  String get noNotesYet => 'Nenhuma nota ainda';

  @override
  String get noNotesBody => 'Anote listas, ideias e planos.';

  @override
  String noNotesMatch(String query) {
    return 'Nenhuma nota corresponde a \"$query\"';
  }

  @override
  String get noPinnedNotes =>
      'Nenhuma nota fixada. Toque e segure uma nota para fixá-la.';

  @override
  String get note => 'Nota';

  @override
  String get pin => 'Fixar';

  @override
  String get unpin => 'Desafixar';

  @override
  String get deleteNote => 'Excluir nota';

  @override
  String get noteDeleted => 'Nota excluída';

  @override
  String get undo => 'Desfazer';

  @override
  String get titleHint => 'Título';

  @override
  String get startTyping => 'Comece a digitar';

  @override
  String editedToday(String time) {
    return 'Editada hoje, $time';
  }

  @override
  String editedYesterday(String time) {
    return 'Editada ontem, $time';
  }

  @override
  String editedOn(String date, String time) {
    return 'Editada em $date, $time';
  }

  @override
  String get savedAutomatically => 'Salvo automaticamente';

  @override
  String get saving => 'Salvando…';

  @override
  String get colorBlue => 'Azul';

  @override
  String get colorPlain => 'Sem cor';

  @override
  String get delete => 'Excluir';

  @override
  String get dirN => 'Norte';

  @override
  String get dirNE => 'Nordeste';

  @override
  String get dirE => 'Leste';

  @override
  String get dirSE => 'Sudeste';

  @override
  String get dirS => 'Sul';

  @override
  String get dirSW => 'Sudoeste';

  @override
  String get dirW => 'Oeste';

  @override
  String get dirNW => 'Noroeste';

  @override
  String compassDialLabel(String direction, int degrees) {
    return 'Bússola apontando para $direction, $degrees graus';
  }

  @override
  String get location => 'Localização';

  @override
  String get accuracy => 'Precisão';

  @override
  String get accuracyHigh => 'Alta';

  @override
  String get accuracyMedium => 'Média';

  @override
  String get accuracyLow => 'Baixa';

  @override
  String get allowLocation => 'Permitir localização';

  @override
  String get compassTip =>
      'Segure o telefone na horizontal. Mova-o em forma de oito para calibrar.';

  @override
  String get noCompassTitle => 'Este telefone não tem bússola';

  @override
  String get noCompassBody =>
      'Este telefone não tem o sensor de que a bússola precisa.';

  @override
  String get readyWhenYouAre => 'Pronto quando você quiser';

  @override
  String lapCurrent(int n, String time) {
    return 'Volta $n · $time';
  }

  @override
  String lapN(int n) {
    return 'Volta $n';
  }

  @override
  String get lap => 'Volta';

  @override
  String get start => 'Iniciar';

  @override
  String get pause => 'Pausar';

  @override
  String get resume => 'Retomar';

  @override
  String get reset => 'Zerar';

  @override
  String get fastest => 'Mais rápida';

  @override
  String get slowest => 'Mais lenta';

  @override
  String get stopwatchTip =>
      'Toque em Volta enquanto ele corre para registrar cada volta. Ele continua contando mesmo se você sair ou fechar o app.';

  @override
  String get stopwatchAtZero => 'Cronômetro zerado';

  @override
  String stopwatchRunningLabel(String time) {
    return 'Cronômetro rodando, $time';
  }

  @override
  String stopwatchPausedLabel(String time) {
    return 'Cronômetro pausado, $time';
  }

  @override
  String hoursCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String secondsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segundos',
      one: '1 segundo',
    );
    return '$_temp0';
  }

  @override
  String get quickAdd => 'Adicionar rápido';

  @override
  String get whatToAdd => 'O que você quer adicionar?';

  @override
  String get close => 'Fechar';

  @override
  String get alarm => 'Alarme';

  @override
  String get alarmSub => 'Toca em um horário definido';

  @override
  String get reminder => 'Lembrete';

  @override
  String get reminderSub => 'Um lembrete na hora certa';

  @override
  String get locationAlarm => 'Alarme por local';

  @override
  String get locationAlarmSub => 'Toca quando você chegar';

  @override
  String get noteSub => 'Anote algo';

  @override
  String get planner => 'Planejador';

  @override
  String upcomingCount(int count) {
    return '$count próximos';
  }

  @override
  String get tabUpcoming => 'Próximos';

  @override
  String get tabDone => 'Concluídos';

  @override
  String get overdue => 'Atrasados';

  @override
  String get later => 'Mais tarde';

  @override
  String dayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get repeatDaily => 'Diário';

  @override
  String get repeatWeekly => 'Semanal';

  @override
  String get repeatOnce => 'Uma vez';

  @override
  String get repeat => 'Repetir';

  @override
  String get noReminders => 'Nenhum lembrete ainda';

  @override
  String get noRemindersBody => 'Adicione um e avisaremos na hora certa.';

  @override
  String get noDoneReminders => 'Nada concluído ainda';

  @override
  String get addReminder => 'Adicionar lembrete';

  @override
  String get markedDone => 'Marcado como concluído';

  @override
  String get markNotDone => 'Marcar como não concluído';

  @override
  String get reminderDeleted => 'Lembrete excluído';

  @override
  String get newReminder => 'Novo lembrete';

  @override
  String get editReminder => 'Editar lembrete';

  @override
  String get reminderWhat => 'Do que devemos lembrar você?';

  @override
  String get details => 'Detalhes';

  @override
  String get optional => 'Opcional';

  @override
  String get when => 'Quando';

  @override
  String get pickDate => 'Escolher data';

  @override
  String get date => 'Data';

  @override
  String get time => 'Hora';

  @override
  String get saveReminder => 'Salvar lembrete';

  @override
  String get deleteReminder => 'Excluir lembrete';

  @override
  String get timePassed => 'Esse horário já passou. Escolha um mais tarde.';

  @override
  String plannerSubtitle(String weekday, int done, int total) {
    return '$weekday · $done de $total concluídos';
  }

  @override
  String timeRange(String start, String end) {
    return '$start às $end';
  }

  @override
  String stepsProgress(int done, int total) {
    return '$done de $total etapas';
  }

  @override
  String unscheduledCount(int count) {
    return 'Sem horário · $count';
  }

  @override
  String get tagHigh => 'Alta';

  @override
  String get tagGoal => 'Meta';

  @override
  String get newTask => 'Nova tarefa';

  @override
  String get editTask => 'Editar tarefa';

  @override
  String get addTask => 'Adicionar tarefa';

  @override
  String get taskField => 'Tarefa';

  @override
  String get day => 'Dia';

  @override
  String get starts => 'Começa';

  @override
  String get noTime => 'Sem horário';

  @override
  String get setTime => 'Definir horário';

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
  String get custom => 'Personalizado';

  @override
  String get duration => 'Duração';

  @override
  String get priority => 'Prioridade';

  @override
  String get priorityLow => 'Baixa';

  @override
  String get priorityMedium => 'Média';

  @override
  String get priorityHigh => 'Alta';

  @override
  String get steps => 'Etapas';

  @override
  String get addStep => 'Adicionar etapa';

  @override
  String get partOfGoal => 'Parte de uma meta';

  @override
  String get none => 'Nenhum';

  @override
  String get remindMe => 'Lembrar-me';

  @override
  String get remindAtStart => 'No início';

  @override
  String remindBefore(String duration) {
    return '$duration antes';
  }

  @override
  String get addToPlanner => 'Adicionar ao planejador';

  @override
  String get saveChanges => 'Salvar alterações';

  @override
  String get deleteTask => 'Excluir tarefa';

  @override
  String get taskDeleted => 'Tarefa excluída';

  @override
  String taskStartsAt(String time) {
    return 'Começa às $time';
  }

  @override
  String get nothingPlanned => 'Nada planejado para este dia';

  @override
  String activeCount(int count) {
    return '$count ativas';
  }

  @override
  String get addGoal => 'Adicionar meta';

  @override
  String get thisWeek => 'Esta semana';

  @override
  String doneOfPlanned(int done, int planned) {
    return '$done de $planned';
  }

  @override
  String get checkInsDone => 'check-ins feitos';

  @override
  String get noGoals => 'Nenhuma meta ainda';

  @override
  String get noGoalsBody => 'Escolha uma coisa pequena para fazer todo dia.';

  @override
  String streakDays(int count) {
    return 'Sequência de $count dias';
  }

  @override
  String moreThisWeek(int count) {
    return 'Faltam $count nesta semana';
  }

  @override
  String get weekTargetMet => 'Concluída nesta semana';

  @override
  String everyDayLinked(String alarm) {
    return 'Todo dia · ligada ao seu alarme $alarm';
  }

  @override
  String get everyDayLinkedAny => 'Todo dia · ligada a um alarme';

  @override
  String todayCountOf(int value, int target, String unit) {
    return 'Hoje · $value de $target $unit';
  }

  @override
  String get daysDaily => 'Diária';

  @override
  String get daysWeekdays => 'Dias úteis';

  @override
  String daysPerWeek(int count) {
    return '$count dias por semana';
  }

  @override
  String reminderAt(String time) {
    return 'lembrete às $time';
  }

  @override
  String weeklyDone(int target, int done) {
    return '$target dias por semana · $done feitos';
  }

  @override
  String addOne(String unit) {
    return '1 $unit';
  }

  @override
  String get newGoal => 'Nova meta';

  @override
  String get editGoal => 'Editar meta';

  @override
  String get whatsYourGoal => 'Qual é a sua meta?';

  @override
  String get goalType => 'Tipo';

  @override
  String get dailyHabit => 'Hábito diário';

  @override
  String get weeklyTarget => 'Meta semanal';

  @override
  String get oneTime => 'Uma vez';

  @override
  String get whichDays => 'Quais dias';

  @override
  String get timesAWeek => 'Vezes por semana';

  @override
  String get goalIcon => 'Ícone';

  @override
  String get off => 'Desligado';

  @override
  String get trackStreak => 'Acompanhar sequência';

  @override
  String get goalReminderInfo =>
      'Um lembrete diário é adicionado aos Lembretes.';

  @override
  String get saveGoal => 'Salvar meta';

  @override
  String get deleteGoal => 'Excluir meta';

  @override
  String get goalDeleted => 'Meta excluída';

  @override
  String countIt(int target, String unit) {
    return 'Contar · $target $unit';
  }

  @override
  String onDate(String date) {
    return 'Em $date';
  }

  @override
  String get completed => 'Concluída';

  @override
  String get decrease => 'Diminuir';

  @override
  String get increase => 'Aumentar';

  @override
  String onOffCount(int on, int off) {
    return '$on ligados · $off desligados';
  }

  @override
  String get addLocationAlarm => 'Adicionar alarme de local';

  @override
  String get watchingLocation => 'Acompanhando sua localização';

  @override
  String get yourPlaces => 'Seus lugares';

  @override
  String distanceAway(String distance) {
    return 'a $distance';
  }

  @override
  String rangToday(String time) {
    return 'Tocou hoje, $time';
  }

  @override
  String get locationTip =>
      'Escolha um ponto no mapa, como seu ponto de ônibus. Toca uma vez quando você chega e depois se desliga.';

  @override
  String get locationAlarmDeleted => 'Alarme de local excluído';

  @override
  String get useMyLocation => 'Usar minha localização';

  @override
  String get saveLocationAlarm => 'Salvar alarme de local';

  @override
  String get pinnedPlace => 'Lugar marcado';

  @override
  String get alwaysLocationTitle => 'Tocar com o app fechado';

  @override
  String get notNow => 'Agora não';

  @override
  String get locationDenied =>
      'A localização está desativada para o Its Time. Ative nos Ajustes para usar alarmes de local.';

  @override
  String locationAlarmAt(String time) {
    return 'Alarme de local · $time';
  }

  @override
  String get locationAlarmOnNotif => 'Um alarme de local está ligado';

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
    return 'cerca de $n min';
  }

  @override
  String ringsWhenAway(String radius) {
    return 'Vai tocar quando você estiver a $radius. Pode relaxar.';
  }

  @override
  String ringsAtRadius(String radius) {
    return 'Toca a $radius';
  }

  @override
  String get liveOn => 'Ligado';

  @override
  String get openMap => 'Abrir mapa';

  @override
  String get stopTracking => 'Parar de acompanhar';

  @override
  String get stopwatchRunning => 'Cronômetro rodando';

  @override
  String get stopwatchPaused => 'Cronômetro pausado';

  @override
  String get turnOffToday => 'Desligar por hoje';

  @override
  String get everyDay => 'Todos os dias';

  @override
  String get nextAlarmIn => 'Próximo alarme em';

  @override
  String get noAlarmsOn => 'Nenhum alarme ativado';

  @override
  String get todayOnly => 'Só hoje';

  @override
  String get alarmSwipeTip =>
      'Dica: deslize um alarme para a esquerda para apagá-lo';

  @override
  String get alarmDeleted => 'Alarme apagado';

  @override
  String alarmSetFor(String time, String left) {
    return 'Alarme para $time, daqui a $left';
  }

  @override
  String get newAlarm => 'Novo alarme';

  @override
  String get editAlarm => 'Editar alarme';

  @override
  String ringsInText(String left) {
    return 'Toca em $left';
  }

  @override
  String get fieldLabel => 'Nome';

  @override
  String get sound => 'Som';

  @override
  String get vibrate => 'Vibrar';

  @override
  String get previewAlarm => 'Testar alarme';

  @override
  String get defaultSound => 'Som padrão';

  @override
  String get alarmSound => 'Som do alarme';

  @override
  String get doneAction => 'Concluir';

  @override
  String get yourMusicSelected => 'SUA MÚSICA · ESCOLHIDA';

  @override
  String get builtInToneSelected => 'TOQUE DO APP · ESCOLHIDO';

  @override
  String fromYourPhone(String length) {
    return 'Do seu telefone · $length';
  }

  @override
  String get fromYourPhonePlain => 'Do seu telefone';

  @override
  String get startFromBestPart => 'Começar na melhor parte';

  @override
  String get volume => 'Volume';

  @override
  String get yourMusic => 'Sua música';

  @override
  String get chooseFromMusic => 'Escolher das suas músicas';

  @override
  String get musicFormats => 'MP3, M4A, WAV ou qualquer música do seu telefone';

  @override
  String songStartsAt(String length, String start) {
    return '$length · Começa em $start';
  }

  @override
  String songRecentlyUsed(String length) {
    return '$length · Usada recentemente';
  }

  @override
  String get recentlyUsed => 'Usada recentemente';

  @override
  String get builtInTones => 'Toques do app';

  @override
  String get toneMorningBreeze => 'Brisa da manhã';

  @override
  String get toneSoftBells => 'Sinos suaves';

  @override
  String get toneClassicBeep => 'Bipe clássico';

  @override
  String get toneCalm => 'Calmo';

  @override
  String get toneGentle => 'Suave';

  @override
  String get toneLoud => 'Alto';

  @override
  String get getLouderSlowly => 'Aumentar o volume aos poucos';

  @override
  String get play => 'Tocar';

  @override
  String get songNotAdded => 'Não foi possível adicionar essa música';

  @override
  String get chooseSong => 'Escolha uma música';

  @override
  String get searchSongs => 'Buscar músicas';

  @override
  String get noSongsOnPhone => 'Nenhuma música neste telefone';

  @override
  String get noMatchingSongs => 'Nenhuma música encontrada';

  @override
  String get musicAccessTitle => 'Permitir acesso às suas músicas';

  @override
  String get musicAccessBody =>
      'Escolha qualquer música do seu telefone para acordar. Ela fica neste telefone.';

  @override
  String get browseFiles => 'Procurar nos arquivos';

  @override
  String get unknownArtist => 'Artista desconhecido';

  @override
  String startPointAt(String time) {
    return 'Ponto de início, $time';
  }

  @override
  String get tapToChangeProfile => 'Toque para mudar o nome ou a foto';

  @override
  String get settingsProfile => 'Perfil';

  @override
  String get settingsNotifications => 'Notificações';

  @override
  String get settingsAppearance => 'Aparência';

  @override
  String get settingsMore => 'Mais';

  @override
  String get settingName => 'Nome';

  @override
  String get profilePicture => 'Foto do perfil';

  @override
  String get notificationsSub => 'Lembretes, metas e dicas';

  @override
  String get reminderAlerts => 'Alertas de lembretes';

  @override
  String get goalNudges => 'Lembretes de metas';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get themeAuto => 'Auto';

  @override
  String get helpAndFeedback => 'Ajuda e feedback';

  @override
  String get rateApp => 'Avalie o It\'s Time';

  @override
  String get privacyPolicy => 'Política de privacidade';

  @override
  String appVersion(String version) {
    return 'It\'s Time · Versão $version';
  }

  @override
  String get notifPausedNote =>
      'Lembretes e lembretes de metas estão pausados. Os alarmes continuam tocando, porque foi você quem os definiu.';

  @override
  String get notifOffInPhone =>
      'As notificações estão desativadas nos ajustes do telefone';

  @override
  String get yourPicture => 'Sua foto';

  @override
  String get changePicture => 'Mudar foto';

  @override
  String get discardChangesTitle => 'Descartar alterações?';

  @override
  String get discard => 'Descartar';

  @override
  String get keepEditing => 'Continuar editando';

  @override
  String nextAlarmWithLabel(String label) {
    return 'Próximo alarme · $label';
  }

  @override
  String get noAlarmSet => 'Nenhum alarme';

  @override
  String ringsWithin(String radius) {
    return 'Toca a $radius';
  }

  @override
  String get addAPlace => 'Adicione um lugar';

  @override
  String get streak => 'Sequência';

  @override
  String streakDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String remindersLeft(int count) {
    return 'faltam $count';
  }

  @override
  String get noRemindersShort => 'Sem lembretes';

  @override
  String get tapToAddOne => 'Toque para adicionar';

  @override
  String get weatherUnavailable => 'Clima indisponível';

  @override
  String get weatherClear => 'Céu limpo';

  @override
  String get weatherPartlyCloudy => 'Parcialmente nublado';

  @override
  String get weatherCloudy => 'Nublado';

  @override
  String get weatherFog => 'Neblina';

  @override
  String get weatherDrizzle => 'Garoa';

  @override
  String get weatherRain => 'Chuva';

  @override
  String get weatherSnow => 'Neve';

  @override
  String get weatherStorm => 'Tempestade';

  @override
  String get weatherWindy => 'Ventando';

  @override
  String weatherLine(String condition, int speed) {
    return '$condition · $speed km/h';
  }

  @override
  String get live => 'Ao vivo';

  @override
  String get onTheWayTo => 'A caminho de';

  @override
  String ringsAtRelax(String radius) {
    return 'Toca a $radius. Pode relaxar.';
  }

  @override
  String get placeWork => 'Trabalho';

  @override
  String get placeBusStop => 'Ponto de ônibus';

  @override
  String get placeStation => 'Estação';

  @override
  String get placeOther => 'Outro';

  @override
  String get trackingNow => 'Acompanhando agora';

  @override
  String get everyWeekday => 'Todo dia útil';

  @override
  String reminderNote(String note) {
    return 'Lembrete: $note';
  }

  @override
  String rangOnDay(String day, String time) {
    return 'Tocou $day, $time';
  }

  @override
  String onArrivalWithin(String radius) {
    return 'Ao chegar · a $radius';
  }

  @override
  String whenLeaveWithin(String radius) {
    return 'Ao sair · a $radius';
  }

  @override
  String get onArrivalWeekdays => 'Ao chegar · seg a sex';

  @override
  String get whenLeaveWeekdays => 'Ao sair · seg a sex';

  @override
  String get stepFindPlace => 'Encontre o lugar';

  @override
  String get stepConfirmAddress => 'Confirme o endereço';

  @override
  String get stepAlarmDetails => 'Detalhes do alarme';

  @override
  String get whereShouldItRing => 'Onde deve tocar?';

  @override
  String get searchPlaceOrAddress => 'Busque um lugar ou endereço';

  @override
  String get currentLocation => 'Local atual';

  @override
  String get useWhereIAm => 'Usar onde estou';

  @override
  String get pickOnMap => 'Escolher no mapa';

  @override
  String get dropAPin => 'Marque você mesmo';

  @override
  String get recentPlaces => 'Recentes';

  @override
  String get dragMapTip => 'Arraste o mapa para mover o marcador';

  @override
  String get findingAddress => 'Buscando o endereço…';

  @override
  String get change => 'Alterar';

  @override
  String get confirmPlace => 'Confirmar lugar';

  @override
  String get placeName => 'Nome';

  @override
  String get ringMe => 'Me avisar';

  @override
  String get whenIArrive => 'Ao chegar';

  @override
  String get whenILeave => 'Ao sair';

  @override
  String get withinLabel => 'Distância';

  @override
  String get everyTime => 'Toda vez';

  @override
  String get addANote => 'Adicionar nota';

  @override
  String get editLocationAlarm => 'Editar alarme de local';

  @override
  String get deleteLocationAlarmTitle => 'Excluir este alarme de local?';

  @override
  String get deleteLocationAlarmBody => 'Ele deixa de acompanhar este lugar.';

  @override
  String get locationAlarmSaved => 'Alarme de local salvo';

  @override
  String get mapType => 'Tipo de mapa';

  @override
  String get mapStandard => 'Padrão';

  @override
  String get mapStandardSub => 'Ruas e lugares';

  @override
  String get mapSatellite => 'Satélite';

  @override
  String get mapSatelliteSub => 'Fotos reais vistas de cima';

  @override
  String get mapTerrain => 'Relevo';

  @override
  String get mapTerrainSub => 'Morros e curvas de nível';

  @override
  String get mapTransit => 'Transporte';

  @override
  String get mapTransitSub => 'Linhas de ônibus e trem';

  @override
  String mapTypeChange(String type) {
    return 'Tipo de mapa: $type. Alterar';
  }

  @override
  String get onTheMap => 'No mapa';

  @override
  String get showMyPlaces => 'Mostrar meus lugares';

  @override
  String get showMyPlacesSub => 'Todos os seus alarmes de local no mapa';

  @override
  String get showRingCircles => 'Mostrar círculos';

  @override
  String get showRingCirclesSub => 'A distância em que cada um toca';

  @override
  String get followMe => 'Me seguir';

  @override
  String get followMeSub => 'Manter o mapa centrado em você';

  @override
  String get trackingLabel => 'Acompanhando';

  @override
  String ringsHere(String radius) {
    return 'Toca aqui · $radius';
  }

  @override
  String get toGo => 'restantes';

  @override
  String get aboutLabel => 'cerca de';

  @override
  String get arriveLabel => 'chegada';

  @override
  String minutesShort(int n) {
    return '$n min';
  }

  @override
  String get batterySaverOn =>
      'Economia de bateria ligada. Verificamos mais vezes quando você se aproxima.';

  @override
  String get ringNow => 'Tocar agora';

  @override
  String get almostThere => 'Você está quase lá!';

  @override
  String get youveLeft => 'Você saiu!';

  @override
  String getReadyToGetOff(String distance) {
    return 'A $distance · prepare-se para descer';
  }

  @override
  String get dontForgetAnything => 'Não esqueça nada';

  @override
  String remindAtRadius(String radius) {
    return 'Avisar a $radius';
  }

  @override
  String get imHereStopAlarm => 'Cheguei, parar alarme';

  @override
  String get noPlacesFoundHint =>
      'Nenhum lugar encontrado. Tente um ponto de referência próximo.';

  @override
  String get cantSearchNow =>
      'Não é possível buscar agora. Verifique sua conexão.';

  @override
  String get retry => 'Tentar de novo';

  @override
  String get clearSearch => 'Limpar';

  @override
  String get needsLocationAccess => 'Precisa de acesso à localização';

  @override
  String get backgroundLocationBody =>
      'Para tocar quando você chegar, o It\'s Time precisa da sua localização em segundo plano. Nunca guardamos nem compartilhamos aonde você vai.';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados',
      one: '1 resultado',
    );
    return '$_temp0';
  }

  @override
  String get couldNotSave => 'Não foi possível salvar. Tente novamente.';

  @override
  String get settingsBackupSupport => 'Backup e suporte';

  @override
  String get cloudBackup => 'Backup na nuvem';

  @override
  String get cloudBackupSub => 'Alarmes, lembretes e notas seguros online';

  @override
  String get supportId => 'ID de suporte';

  @override
  String get supportIdCopied =>
      'ID de suporte copiado. Compartilhe quando falar conosco.';

  @override
  String get cloudBackupOffTitle => 'Desativar o backup na nuvem?';

  @override
  String get cloudBackupOffBody =>
      'Sua cópia online será apagada. Tudo continua neste celular.';

  @override
  String get turnOff => 'Desativar';

  @override
  String get cloudBackupOffFailed =>
      'Não foi possível desativar o backup. Verifique sua conexão e tente de novo.';
}
